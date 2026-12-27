// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import ScaleCore
import SwiftUI
import UniformTypeIdentifiers

/// Dati in corso di compilazione: finché manca qualcosa non c'è un profilo, così nessuno parte con valori non suoi.
struct ProfileDraft {
    var sex: Sex?
    var birthDate: Date?
    var heightCm: Double?

    init() {}
    init(_ p: Profile) { (sex, birthDate, heightCm) = (p.sex, p.birthDate, p.heightCm) }

    var profile: Profile? {
        guard let sex, let birthDate, let heightCm else { return nil }
        return Profile(sex: sex, birthDate: birthDate, heightCm: heightCm)
    }
}

struct ProfileFields: View {
    @Environment(AppModel.self) private var model
    @Binding var draft: ProfileDraft

    var body: some View {
        Section {
            Picker("Sesso", selection: $draft.sex) {
                if draft.sex == nil { Text("Scegli").tag(Sex?.none) }
                Text("Uomo").tag(Sex?.some(.male))
                Text("Donna").tag(Sex?.some(.female))
            }
            if let birthDate = draft.birthDate {
                DatePicker("Data di nascita", selection: .init(get: { birthDate }, set: { draft.birthDate = $0 }),
                           in: ...Date.now, displayedComponents: .date)
            } else {
                LabeledContent("Data di nascita") {
                    Button("Scegli") { draft.birthDate = Calendar.current.date(byAdding: .year, value: -40, to: .now) }
                }
            }
            if draft.heightCm != nil {
                Picker("Altezza", selection: $draft.heightCm) {
                    ForEach(100...220, id: \.self) { Text("\($0) cm").tag(Double?.some(Double($0))) }
                }
            } else {
                // Parte da un valore centrale: l'elenco si apre lì e non da 100 cm.
                LabeledContent("Altezza") { Button("Scegli") { draft.heightCm = 170 } }
            }
            Button("Compila da Apple Salute", systemImage: "square.and.arrow.down") {
                Task {
                    guard let found = await model.readHealthProfile() else { return }
                    var updated = draft
                    if let v = found.sex { updated.sex = v }
                    if let v = found.birthDate { updated.birthDate = v }
                    if let v = found.heightCm { updated.heightCm = min(220, max(100, v.rounded())) }
                    if found.sex == nil, found.birthDate == nil, found.heightCm == nil {
                        model.alert = .init(title: String(localized: "Nessun dato trovato"),
                                            message: String(localized: "Sesso, data di nascita e altezza non sono in Apple Salute, oppure Pesata non può leggerli."))
                    }
                    draft = updated
                }
            }
        } footer: {
            Text("Servono per calcolare la composizione corporea. Per confrontare i valori con l'app Laica usa gli stessi dati.")
        }
    }
}

struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    @State private var draft = ProfileDraft()
    @State private var useHealth = true
    @State private var pickingBackup = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: "scalemass.fill").font(.largeTitle).foregroundStyle(.tint).accessibilityHidden(true)
                        Text("Ciao!").font(.largeTitle.bold())
                        Text("Inserisci i tuoi dati, poi sali sulla bilancia con l'app aperta.")
                            .foregroundStyle(.secondary)
                    }
                }
                .listRowBackground(Color.clear)
                ProfileFields(draft: $draft)
                Section {
                    Toggle("Salva in Apple Salute", isOn: $useHealth)
                } footer: {
                    Text("Peso, BMI, massa grassa e massa magra. Le altre misure restano nell'app: Apple Salute non le prevede.")
                }
                Section {
                    if model.backupEnabled {
                        LabeledContent("Pesate recuperate", value: model.weighings.count.formatted())
                    } else {
                        Button("Ripristina da un backup", systemImage: "arrow.counterclockwise") { pickingBackup = true }
                            .fileImporter(isPresented: $pickingBackup, allowedContentTypes: [.folder]) { result in
                                if case .success(let url) = result { Task { await model.restoreAtSetup(from: url) } }
                            }
                    }
                } footer: {
                    Text(model.backupEnabled
                         ? "Il backup continuerà ad aggiornarsi in questa cartella."
                         : "Facoltativo. Se hai già usato Pesata, scegli la cartella del backup, per esempio in iCloud Drive.")
                }
            }
            .bottomBar {
                Button {
                    guard let profile = draft.profile else { return }
                    Task {
                        // Prima il profilo: la configurazione non resta appesa a Salute.
                        model.save(profile)
                        if useHealth { await model.setHealthEnabled(true) }
                        model.activate()
                    }
                } label: {
                    Text("Inizia").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent).controlSize(.large).tint(.brandFill)
                .disabled(draft.profile == nil)
                .padding(16)
            }
        }
    }
}

struct SettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationStack {
            Form {
                ProfileFields(draft: .init(get: { model.profile.map(ProfileDraft.init) ?? ProfileDraft() },
                                           set: { if let p = $0.profile { model.save(p) } }))
                Section {
                    Toggle("Sincronizza con Apple Salute", isOn: .init(
                        get: { model.healthEnabled },
                        set: { on in Task { await model.setHealthEnabled(on) } }))
                    if model.healthEnabled, let error = model.healthError {
                        Text(error).font(.footnote).foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Apple Salute")
                } footer: {
                    Text("Scrive peso, BMI, massa grassa e massa magra.")
                }
                BackupSection()
                Section {
                    NavigationLink("Significato delle misure") { MetricsGuideView() }
                    NavigationLink("Diagnostica bilancia") { DiagnosticsView() }
                    NavigationLink("Scrivi su GitHub") { ReportView() }
                    NavigationLink("Informazioni") { AboutView() }
                } footer: {
                    Text("La composizione corporea è una stima, non un dato medico. Le modifiche al profilo valgono dalle pesate successive.")
                }
            }
            .navigationTitle("Profilo")
        }
    }
}

struct BackupSection: View {
    @Environment(AppModel.self) private var model
    @State private var pickingFolder = false
    @State private var pickingFile = false

    var body: some View {
        Section {
            if model.backupEnabled {
                LabeledContent("Cartella", value: model.backupInfo?.name ?? "–")
                LabeledContent("Ultimo backup",
                               value: model.lastBackup?.formatted(date: .abbreviated, time: .shortened) ?? "–")
                if let error = model.backupError {
                    Label(error, systemImage: "exclamationmark.triangle").font(.footnote)
                } else if let info = model.backupInfo, !info.isInICloud {
                    Label("Questa cartella non è in iCloud Drive.", systemImage: "exclamationmark.triangle")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            Button(model.backupEnabled ? "Cambia cartella" : "Attiva backup automatico") { pickingFolder = true }
                .fileImporter(isPresented: $pickingFolder, allowedContentTypes: [.folder]) { result in
                    if case .success(let url) = result { Task { await model.enableBackup(in: url) } }
                }
            Button("Ripristina da un file") { pickingFile = true }
                .fileImporter(isPresented: $pickingFile, allowedContentTypes: [.json]) { result in
                    if case .success(let url) = result { Task { await model.restoreBackup(from: url) } }
                }
            if model.backupEnabled {
                Button("Disattiva backup", role: .destructive) { model.disableBackup() }
            }
        } header: {
            Text("Backup")
        } footer: {
            Text(model.backupEnabled
                 ? "Il file si aggiorna dopo ogni pesata. Se lo disattivi, l'ultimo backup resta nella cartella."
                 : "Scegli una cartella in iCloud Drive: Pesata ci salva lo storico dopo ogni pesata. Se contiene già un backup, le pesate mancanti vengono recuperate.")
        }
    }
}

struct DiagnosticsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Form {
            if let p = model.lastPacket {
                let hex = p.data.map { String(format: "%02X", $0) }.joined(separator: " ")
                Section("Ultimo pacchetto") {
                    LabeledContent("Ricevuto", value: p.date.formatted(date: .omitted, time: .standard))
                    LabeledContent("Nome", value: p.name ?? "–")
                    LabeledContent("Segnale", value: "\(p.rssi) dBm")
                    LabeledContent("Connettibile", value: p.connectable.map { $0 ? String(localized: "sì") : String(localized: "no") } ?? "–")
                    LabeledContent("Servizi", value: p.services.isEmpty ? String(localized: "nessuno") : p.services.joined(separator: ", "))
                    Text(hex).font(.footnote.monospaced()).textSelection(.enabled)
                }
                Section("Decodifica") {
                    if let f = p.frame {
                        LabeledContent("Peso", value: "\(f.weightKg.text(2)) kg")
                        LabeledContent("Impedenza", value: f.impedance.map(String.init) ?? "–")
                        LabeledContent("Stato", value: String(format: "0x%02X", f.status))
                        LabeledContent("Modo", value: String(format: "0x%02X", f.mode))
                    } else {
                        Text("Formato non riconosciuto. Copia il pacchetto qui sopra per analizzarlo.")
                    }
                }
            } else {
                ContentUnavailableView("In ascolto", systemImage: "antenna.radiowaves.left.and.right",
                                       description: Text("Sali sulla bilancia: qui compariranno i dati grezzi ricevuti."))
            }
            CaptureSection()
        }
        .navigationTitle("Diagnostica")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct CaptureSection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Section {
            if model.isCapturing {
                Button("Ferma registrazione", role: .destructive) { model.stopCapture() }
            } else {
                Button("Registra per una segnalazione") { model.startCapture() }
            }
            if let log = model.capture {
                LabeledContent("Pacchetti", value: "\(log.lines.count)")
                LabeledContent("Dispositivi", value: "\(log.deviceCount)")
                if !model.isCapturing, !log.lines.isEmpty {
                    let text = log.report(app: AboutView.version, system: UIDevice.current.systemVersion)
                    NavigationLink("Rileggi il log") {
                        ScrollView {
                            Text(text).font(.caption2.monospaced()).textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading).padding()
                        }
                        .navigationTitle("Log")
                    }
                    ShareLink("Condividi il log", item: text)
                    NavigationLink("Scrivi su GitHub") { ReportView() }
                }
            }
        } header: {
            Text("La tua bilancia non funziona?")
        } footer: {
            Text("Avvia la registrazione e pesati: dura al massimo un minuto. Il log contiene il peso, i dati grezzi della bilancia e i nomi dei dispositivi Bluetooth vicini, esclusi quelli Apple. Rileggilo prima di pubblicarlo.")
        }
    }
}
