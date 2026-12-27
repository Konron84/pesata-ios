// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import CoreBluetooth
import Observation
import ScaleCore
import SwiftUI

@MainActor @Observable
final class AppModel {
    private(set) var profile: Profile?
    /// Dalla più recente alla più vecchia.
    private(set) var weighings: [Weighing] = []
    private(set) var session = WeighingSession.State.idle
    private(set) var bluetooth = CBManagerState.unknown
    /// Peso molto diverso dal precedente: forse è salito qualcun altro.
    var pending: Weighing?
    private(set) var healthEnabled: Bool
    private(set) var healthError: String?
    private(set) var lastPacket: ScaleScanner.Packet?
    struct Notice {
        let title: String
        let message: String
    }
    var alert: Notice?
    enum Section { case today, trends, profile }
    var tab = Section.today
    private(set) var backupInfo: BackupFolder.Info?
    private(set) var backupError: String?
    private(set) var lastBackup: Date? {
        didSet { defaults.set(lastBackup, forKey: "lastBackup") }
    }

    private static let suspiciousDeltaKg = 5.0

    private let scanner = ScaleScanner()
    private let health = HealthStore()
    private let defaults = UserDefaults.standard
    private var tracker = WeighingSession()
    @ObservationIgnored private var log = PacketLog()
    private var ticker: Task<Void, Never>?
    private var isSyncing = false
    private var isBackingUp = false
    private var backupFolder: BackupFolder? {
        didSet { defaults.set(backupFolder?.bookmark, forKey: "backupFolder") }
    }
    /// Resta vero finché le ultime modifiche non sono arrivate nella cartella.
    private var backupNeeded: Bool {
        didSet { defaults.set(backupNeeded, forKey: "backupNeeded") }
    }
    /// Pesate cancellate dall'app ma non ancora da Salute.
    private var pendingDeletes: [UUID] {
        didSet { defaults.set(pendingDeletes.map(\.uuidString), forKey: "pendingDeletes") }
    }

    init() {
        healthEnabled = defaults.bool(forKey: "healthEnabled")
        pendingDeletes = (defaults.stringArray(forKey: "pendingDeletes") ?? []).compactMap(UUID.init)
        profile = defaults.data(forKey: "profile").flatMap { try? JSONDecoder().decode(Profile.self, from: $0) }
        backupFolder = defaults.data(forKey: "backupFolder").map(BackupFolder.init(bookmark:))
        backupNeeded = defaults.bool(forKey: "backupNeeded")
        lastBackup = defaults.object(forKey: "lastBackup") as? Date
        load()
        scanner.onState = { [weak self] state in
            MainActor.assumeIsolated { self?.bluetooth = state }
        }
        scanner.onPacket = { [weak self] packet in
            MainActor.assumeIsolated { self?.receive(packet) }
        }
    }

    // MARK: Ciclo di vita

    func activate() {
        guard profile != nil else { return }
        scanner.start()
        // L'iPhone resta acceso mentre ci si pesa, ma non per sempre.
        UIApplication.shared.isIdleTimerDisabled = true
        let start = Date.now
        ticker?.cancel()
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard let self, !Task.isCancelled else { return }
                self.handle(self.tracker.tick(at: .now))
                if Date.now.timeIntervalSince(start) > 180 { UIApplication.shared.isIdleTimerDisabled = false }
            }
        }
        Task { await syncHealth() }
        Task { await syncBackup() }
    }

    func deactivate() {
        stopCapture()
        scanner.stop()
        ticker?.cancel()
        UIApplication.shared.isIdleTimerDisabled = false
        // Non perde un peso già bloccato se l'app viene chiusa subito.
        handle(tracker.acceptWeightOnly())
    }

    // MARK: Registrazione per le segnalazioni

    private(set) var isCapturing = false
    /// Copia aggiornata una volta al secondo: i pacchetti arrivano molto più spesso.
    private(set) var capture: CaptureLog?

    func startCapture() {
        scanner.capture = CaptureLog(start: .now)
        capture = scanner.capture
        isCapturing = true
        Task { [weak self] in
            for _ in 0..<60 {
                try? await Task.sleep(for: .seconds(1))
                guard let self, self.isCapturing else { return }
                self.capture = self.scanner.capture
                if self.capture?.isFull == true { break }
            }
            self?.stopCapture()
        }
    }

    func stopCapture() {
        guard isCapturing else { return }
        capture = scanner.capture
        scanner.capture = nil
        isCapturing = false
    }

    // MARK: Pesata

    private func receive(_ packet: ScaleScanner.Packet) {
        lastPacket = packet
        log.add(packet)
        if let frame = packet.frame { handle(tracker.ingest(frame, at: packet.date)) }
    }

    func acceptWeightOnly() { handle(tracker.acceptWeightOnly()) }

    private func handle(_ result: WeighingSession.Result?) {
        if session != tracker.state { session = tracker.state }
        guard let result, let profile else { return }
        let new = Weighing(result: result, profile: profile)

        if let current = pending, let merged = current.completed(by: new) {
            pending = merged
        } else if let last = weighings.first, let merged = last.completed(by: new) {
            weighings[0] = merged
            commit()
        } else if let last = weighings.first, new.isRepeat(of: last) {
            return
        } else if let last = weighings.first, abs(last.weightKg - new.weightKg) > Self.suspiciousDeltaKg {
            pending = new
        } else {
            add(new)
        }
    }

    func confirmPending() {
        guard let new = pending else { return }
        pending = nil
        add(new)
    }

    private func add(_ w: Weighing) {
        weighings.append(w)
        weighings.sort { $0.date > $1.date }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        AccessibilityNotification.Announcement(String(localized: "Pesata salvata: \(w.weightKg.text()) kg")).post()
        commit()
    }

    func delete(_ w: Weighing) {
        weighings.removeAll { $0.id == w.id }
        if w.syncedRevision != nil { pendingDeletes.append(w.id) }
        commit()
    }

    private func commit() {
        persist()
        backupNeeded = true
        Task { await syncHealth() }
        Task { await syncBackup() }
    }

    // MARK: Profilo

    func save(_ profile: Profile) {
        self.profile = profile
        defaults.set(try? JSONEncoder().encode(profile), forKey: "profile")
    }

    func readHealthProfile() async -> (sex: Sex?, birthDate: Date?, heightCm: Double?)? {
        do { return try await health.readProfile() } catch {
            alert = .init(title: String(localized: "Lettura non riuscita"), message: error.localizedDescription)
            return nil
        }
    }

    // MARK: Apple Salute

    func setHealthEnabled(_ on: Bool) async {
        healthEnabled = on
        defaults.set(on, forKey: "healthEnabled")
        healthError = nil
        guard on else { return }
        do {
            try await health.requestWriteAccess()
        } catch {
            healthError = error.localizedDescription
        }
        await syncHealth()
    }

    func syncHealth() async {
        guard healthEnabled, !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }
        do {
            // Anche senza nulla da inviare: altrimenti un permesso negato non si vedrebbe.
            try health.checkWriteAccess()
            while let id = pendingDeletes.first {
                try await health.delete(id)
                pendingDeletes.removeAll { $0 == id }
            }
            while let next = weighings.first(where: \.needsSync) {
                try await health.save(next)
                if let i = weighings.firstIndex(where: { $0.id == next.id }) {
                    weighings[i].syncedRevision = next.revision
                    persist()
                } else {
                    // Cancellata mentre la stavamo scrivendo.
                    pendingDeletes.append(next.id)
                    try await health.delete(next.id)
                    pendingDeletes.removeAll { $0 == next.id }
                }
            }
            healthError = nil
        } catch {
            // Resta in coda: si riprova alla prossima apertura o pesata.
            healthError = error.localizedDescription
        }
    }

    // MARK: Backup

    var backupEnabled: Bool { backupFolder != nil }

    /// Se nella cartella c'è già un backup prima lo unisce: un'app appena installata non lo sovrascrive.
    func enableBackup(in url: URL) async {
        do {
            let folder = try BackupFolder(picked: url)
            var added = 0
            if let data = try await folder.read() { added = merge(try WeighingBackup.decode(data)) }
            backupInfo = nil
            backupError = nil
            backupFolder = folder
            commit()
            if added > 0 { alert = Self.restored(added) }
        } catch {
            alert = .init(title: String(localized: "Backup non attivato"), message: error.localizedDescription)
        }
    }

    /// Al primo avvio: recupera lo storico e riattiva il backup, ma solo se nella cartella ce n'è già uno.
    func restoreAtSetup(from url: URL) async {
        do {
            guard try await BackupFolder(picked: url).read() != nil else {
                alert = .init(title: String(localized: "Nessun backup trovato"),
                              message: String(localized: "In questa cartella non c'è un backup di Pesata."))
                return
            }
            await enableBackup(in: url)
        } catch {
            alert = .init(title: String(localized: "Ripristino non riuscito"), message: error.localizedDescription)
        }
    }

    /// Il file già salvato resta dov'è.
    func disableBackup() {
        backupFolder = nil
        backupInfo = nil
        backupError = nil
        lastBackup = nil
    }

    func restoreBackup(from url: URL) async {
        do {
            let added = merge(try WeighingBackup.decode(try await BackupFolder.readPicked(url)))
            commit()
            alert = Self.restored(added)
        } catch {
            alert = .init(title: String(localized: "Ripristino non riuscito"), message: error.localizedDescription)
        }
    }

    private static func restored(_ added: Int) -> Notice {
        let text = switch added {
        case 0: String(localized: "Tutte le pesate del backup erano già presenti.")
        case 1: String(localized: "1 pesata recuperata dal backup.")
        default: String(localized: "\(added) pesate recuperate dal backup.")
        }
        return .init(title: String(localized: "Ripristino completato"), message: text)
    }

    private func merge(_ backup: WeighingBackup) -> Int {
        let result = backup.merged(into: weighings)
        weighings = result.weighings
        let present = Set(weighings.map(\.id))
        pendingDeletes.removeAll { present.contains($0) }
        return result.added
    }

    func syncBackup() async {
        guard let folder = backupFolder, !isBackingUp else { return }
        isBackingUp = true
        defer { isBackingUp = false }
        do {
            if backupInfo == nil { backupInfo = try await folder.info() }
            while backupNeeded, backupFolder?.bookmark == folder.bookmark {
                backupNeeded = false
                do {
                    try await folder.write(WeighingBackup(weighings: weighings).encoded())
                } catch {
                    backupNeeded = true
                    throw error
                }
                if backupFolder?.bookmark == folder.bookmark { lastBackup = .now }
            }
            backupError = nil
        } catch {
            // Si riprova alla prossima apertura o pesata; intanto lo segnala la schermata Oggi, senza interrompere.
            backupError = error.localizedDescription
        }
        // La cartella è cambiata mentre si scriveva nella precedente.
        if let current = backupFolder, current.bookmark != folder.bookmark {
            backupNeeded = true
            Task { await syncBackup() }
        }
    }

    // MARK: Archivio

    private static let fileURL = URL.applicationSupportDirectory.appending(path: "weighings.json")

    private func load() {
        guard let data = try? Data(contentsOf: Self.fileURL) else { return }
        do {
            weighings = try JSONDecoder().decode([Weighing].self, from: data)
        } catch {
            // Non sovrascrive mai un archivio illeggibile: lo mette da parte.
            let backup = Self.fileURL.deletingPathExtension()
                .appendingPathExtension("\(Int(Date.now.timeIntervalSince1970)).bak")
            try? FileManager.default.moveItem(at: Self.fileURL, to: backup)
            // Senza storico il backup buono verrebbe sovrascritto: si riattiva scegliendo di nuovo la cartella.
            let hadBackup = backupFolder != nil
            disableBackup()
            alert = .init(title: String(localized: "Storico non leggibile"),
                          message: String(localized: "Il file è stato messo da parte.")
                + (hadBackup ? " " + String(localized: "Per recuperarlo riattiva il backup nel Profilo scegliendo la stessa cartella.") : ""))
        }
    }

    private func persist() {
        do {
            try FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
            try JSONEncoder().encode(weighings)
                .write(to: Self.fileURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } catch {
            alert = .init(title: String(localized: "Salvataggio non riuscito"), message: error.localizedDescription)
        }
    }

    // MARK: Simulatore

    #if targetEnvironment(simulator)
    /// Il simulatore non ha Bluetooth: manda pacchetti finti nello stesso percorso di quelli veri.
    func simulateWeighing(kg: Double, impedance: Int?) {
        func send(_ raw: Int, _ z: Int, _ status: UInt8) {
            var b: [UInt8] = [0x02, 0xA1, 0x09, 0xFF, UInt8(raw >> 8), UInt8(raw & 0xFF),
                              UInt8(z >> 8), UInt8(z & 0xFF), status, 0xFF, 0xFF, 0x21]
            b.append(b.reduce(0, &+))
            b.append(0xAA)
            let data = Data(b)
            receive(.init(data: data, frame: ScaleFrame(manufacturerData: data), name: "YoHealth (simulata)",
                          services: [], rssi: -50, date: .now))
        }
        let raw = Int((kg * 10).rounded())
        Task {
            for part in [0.4, 0.8, 0.97, 1.01] {
                send(Int(Double(raw) * part), 0xFFFF, 0x80)
                try? await Task.sleep(for: .seconds(0.5))
            }
            send(raw, 0xFFFF, 0x82)
            try? await Task.sleep(for: .seconds(2.5))
            if let impedance { send(raw, impedance, 0x86) }
        }
    }

    /// Storico di esempio, solo per provare il grafico.
    func seedHistory() {
        guard let profile, weighings.isEmpty else { return }
        weighings = (1...40).map { i in
            let kg = 78.4 + Double(i) * 0.07 + sin(Double(i) * 1.3) * 0.4
            return Weighing(result: .init(weightKg: (kg * 10).rounded() / 10, impedance: 540 + (i * 7) % 30,
                                          date: .now.addingTimeInterval(-Double(i) * 2.2 * 86400)), profile: profile)
        }
        commit()
    }
    #endif
}
