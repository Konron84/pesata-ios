// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import ScaleCore
import SwiftUI

/// Compila la segnalazione e apre GitHub: l'invio lo fa la persona dal proprio account.
struct ReportView: View {
    private enum Kind { case test, suggestion }

    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @State private var kind = Kind.test
    @State private var scale = ""
    @State private var outcome = ReportLink.Outcome.works
    @State private var text = ""
    @State private var copied = false

    var body: some View {
        Form {
            Section {
                Picker("Tipo", selection: $kind) {
                    Text("Prova").tag(Kind.test)
                    Text("Suggerimento").tag(Kind.suggestion)
                }
                .pickerStyle(.segmented)
            }
            if kind == .test {
                Section("Bilancia") {
                    TextField("Marca e modello", text: $scale).autocorrectionDisabled()
                    Picker("Com'è andata", selection: $outcome) {
                        Text("Funziona tutto").tag(ReportLink.Outcome.works)
                        Text("Solo il peso").tag(ReportLink.Outcome.weightOnly)
                        Text("Valori sbagliati").tag(ReportLink.Outcome.wrongValues)
                        Text("Non viene rilevata").tag(ReportLink.Outcome.notDetected)
                    }
                }
            }
            Section {
                TextField(kind == .test ? "Note (facoltative)" : "Cosa miglioreresti?", text: $text, axis: .vertical)
                    .lineLimit(4...12)
            } header: {
                Text("Messaggio")
            } footer: {
                Text("Aggiunto in automatico: \(Self.device)")
            }
            if kind == .test {
                Section {
                    if let log = model.capture, !model.isCapturing, !log.lines.isEmpty {
                        Button(copied ? "Log copiato" : "Copia il log", systemImage: copied ? "checkmark" : "doc.on.doc") {
                            UIPasteboard.general.string = log.report(app: AboutView.version,
                                                                     system: UIDevice.current.systemVersion)
                            copied = true
                        }
                    } else {
                        NavigationLink("Registra un log") { DiagnosticsView() }
                    }
                } footer: {
                    Text("Il log contiene il peso: non viene aggiunto da solo. Copialo e incollalo nel campo Log su GitHub.")
                }
            }
            Section {
                Button("Continua su GitHub", systemImage: "arrow.up.forward.square") {
                    if let link { openURL(link) }
                }
                .disabled(!isComplete)
                .opacity(isComplete ? 1 : 0.4)
            } footer: {
                Text("Si apre GitHub con il modulo già compilato. Serve un account gratuito, e nulla viene inviato finché non confermi lì. Le segnalazioni sono pubbliche: non scrivere dati personali.")
            }
        }
        .navigationTitle("Scrivi su GitHub")
        .navigationBarTitleDisplayMode(.inline)
        .scrollDismissesKeyboard(.interactively)
    }

    private var isComplete: Bool {
        !(kind == .test ? scale : text).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var link: URL? {
        switch kind {
        case .test: ReportLink.test(scale: scale.trimmingCharacters(in: .whitespacesAndNewlines), outcome: outcome,
                                    device: Self.device, notes: text)
        case .suggestion: ReportLink.suggestion(text, device: Self.device)
        }
    }

    /// Per esempio "iPhone14,5, iOS 18.0, Pesata 0.2.3": il modello, mai il nome dato al telefono.
    private static let device: String = {
        var info = utsname()
        uname(&info)
        let model = withUnsafeBytes(of: &info.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
        return "\(model), iOS \(UIDevice.current.systemVersion), Pesata \(AboutView.version)"
    }()
}
