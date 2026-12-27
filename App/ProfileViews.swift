// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import ScaleCore
import SwiftUI
import UniformTypeIdentifiers

struct ProfileFields: View {
    @Environment(AppModel.self) private var model
    @Binding var profile: Profile

    var body: some View {
        Section {
            Picker("Sesso", selection: $profile.sex) {
                Text("Uomo").tag(Sex.male)
                Text("Donna").tag(Sex.female)
            }
            DatePicker("Data di nascita", selection: $profile.birthDate, in: ...Date.now, displayedComponents: .date)
            Stepper("Altezza: \(Int(profile.heightCm)) cm", value: $profile.heightCm, in: 100...220)
            Button("Compila da Apple Salute", systemImage: "heart") {
                Task {
                    guard let found = await model.readHealthProfile() else { return }
                    var updated = profile
                    if let v = found.sex { updated.sex = v }
                    if let v = found.birthDate { updated.birthDate = v }
                    if let v = found.heightCm { updated.heightCm = min(220, max(100, v.rounded())) }
                    if found.sex == nil, found.birthDate == nil, found.heightCm == nil {
                        model.alert = String(localized: "In Salute non ho trovato (o non posso leggere) sesso, data di nascita e altezza.")
                    }
                    profile = updated
                }
            }
        } footer: {
            Text("Servono per calcolare la composizione corporea. Per confrontare i valori con l'app Laica usa gli stessi dati.")
        }
    }

    static var initial: Profile {
        Profile(sex: .male, birthDate: Calendar.current.date(byAdding: .year, value: -40, to: .now) ?? .now, heightCm: 170)
    }
}

struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    @State private var profile = ProfileFields.initial
    @State private var useHealth = true

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: "scalemass.fill").font(.largeTitle).foregroundStyle(.tint)
                        Text("Ciao!").font(.largeTitle.bold())
                        Text("Dimmi qualcosa di te, poi ti basterà salire sulla bilancia con l'app aperta.")
                            .foregroundStyle(.secondary)
                    }
                }
                .listRowBackground(Color.clear)
                ProfileFields(profile: $profile)
                Section {
                    Toggle("Salva in Apple Salute", isOn: $useHealth)
                } footer: {
                    Text("Peso, BMI, massa grassa e massa magra. Le altre misure restano nell'app: Salute non le prevede.")
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    Task {
                        // Prima il profilo: la configurazione non resta appesa a Salute.
                        model.save(profile)
                        if useHealth { await model.setHealthEnabled(true) }
                        model.activate()
                    }
                } label: {
                    Text("Inizia").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent).controlSize(.large)
                .padding(16)
                .background(.bar)
            }
        }
    }
}

struct SettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationStack {
            Form {
                ProfileFields(profile: .init(get: { model.profile ?? ProfileFields.initial },
                                             set: { model.save($0) }))
                Section {
                    Toggle("Sincronizza con Salute", isOn: .init(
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
                    Label(error, systemImage: "exclamationmark.triangle").font(.footnote).foregroundStyle(.red)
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
