// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import CoreBluetooth
import ScaleCore
import SwiftUI

struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var weightSize = 76.0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if let problem = bluetoothProblem { bluetoothBanner(problem) }
                    if let error = model.backupError { backupBanner(error) }
                    hero
                    if let pending = model.pending { confirmCard(pending) }
                    if !isLive, let last = model.weighings.first {
                        MetricsGrid(weighing: last)
                        healthRow(last)
                    }
                    #if targetEnvironment(simulator)
                    simulatorControls
                    #endif
                }
                .padding(16)
                .animation(reduceMotion ? nil : .snappy, value: model.session)
                .animation(reduceMotion ? nil : .snappy, value: model.weighings)
            }
            .background(Color.page)
            .navigationTitle("Oggi")
        }
    }

    private var isLive: Bool {
        switch model.session {
        case .measuring, .stable: true
        default: false
        }
    }

    // MARK: Peso

    private var hero: some View {
        VStack(spacing: 10) {
            switch model.session {
            case .measuring(let kg):
                caption(String(localized: "Misurazione in corso…"), symbol: "waveform")
                weight(kg)
                Text("Resta fermo, a piedi nudi").foregroundStyle(.secondary)
            case .stable(let kg):
                caption(String(localized: "Peso rilevato"), symbol: "checkmark")
                weight(kg)
                HStack(spacing: 8) {
                    ProgressView()
                    Text("Analisi della composizione…").foregroundStyle(.secondary)
                }
                Button("Salva solo il peso") { model.acceptWeightOnly() }
                    .buttonStyle(.bordered).controlSize(.large)
            case .idle, .finished:
                if let last = model.weighings.first {
                    caption(last.date.formatted(.relative(presentation: .named)).capitalizedFirst, symbol: "clock")
                    weight(last.weightKg)
                    delta(last)
                } else {
                    Image(systemName: "scalemass").font(.system(size: weightSize * 0.7)).foregroundStyle(.tint).accessibilityHidden(true)
                    Text("Sali sulla bilancia").font(.title2.bold())
                }
                Text("Tieni l'app aperta e sali a piedi nudi: la pesata si salva da sola.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .padding(.horizontal, 20)
        .background(Color.card, in: .rect(cornerRadius: 28))
    }

    private func caption(_ text: String, symbol: String) -> some View {
        Label(text, systemImage: symbol).font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
    }

    private func weight(_ kg: Double) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(kg.text())
                .font(.system(size: weightSize, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText(value: kg))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
            Text("kg").font(.title2.weight(.medium)).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private func delta(_ last: Weighing) -> some View {
        if let previous = model.weighings.dropFirst().first {
            let d = last.weightKg - previous.weightKg
            Label(abs(d) < 0.05 ? "Stabile rispetto alla pesata precedente"
                                : "\(d.signed()) kg dalla pesata precedente",
                  systemImage: abs(d) < 0.05 ? "equal" : d > 0 ? "arrow.up.right" : "arrow.down.right")
                .font(.subheadline)
        }
    }

    // MARK: Avvisi

    private func confirmCard(_ w: Weighing) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Sei tu?").font(.headline)
            Text("\(w.weightKg.text()) kg è molto diverso dalla tua ultima pesata. Verrà salvata solo se confermi.")
                .foregroundStyle(.secondary)
            AdaptiveStack {
                Button("Sì, salva") { model.confirmPending() }.buttonStyle(.borderedProminent).tint(.brandFill)
                Button("Scarta", role: .destructive) { model.pending = nil }.buttonStyle(.bordered).tint(.red)
            }
            .controlSize(.large)
        }
        .cardStyle()
    }

    private func healthRow(_ w: Weighing) -> some View {
        AdaptiveStack {
            Image(systemName: !model.healthEnabled ? "arrow.triangle.2.circlepath"
                  : w.needsSync ? "exclamationmark.arrow.triangle.2.circlepath" : "checkmark.circle.fill")
                .foregroundStyle(model.healthEnabled && !w.needsSync ? .green : .secondary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(!model.healthEnabled ? "Apple Salute non attivo"
                     : w.needsSync ? "In attesa di Apple Salute" : "Salvato in Apple Salute")
                if model.healthEnabled, let error = model.healthError {
                    Text(error).font(.footnote).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            Group {
                if !model.healthEnabled {
                    Button("Attiva") { Task { await model.setHealthEnabled(true) } }
                } else if w.needsSync {
                    Button("Riprova") { Task { await model.setHealthEnabled(true) } }
                }
            }
            .buttonStyle(.bordered).controlSize(.large)
        }
        .cardStyle()
    }

    private var bluetoothProblem: String? {
        switch model.bluetooth {
        case .poweredOff: String(localized: "Il Bluetooth è spento. Attivalo per ricevere le pesate.")
        case .unauthorized: String(localized: "Pesata non ha il permesso di usare il Bluetooth.")
        #if !targetEnvironment(simulator)
        case .unsupported: String(localized: "Questo dispositivo non supporta il Bluetooth LE.")
        #endif
        default: nil
        }
    }

    private func bluetoothBanner(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(text, systemImage: "antenna.radiowaves.left.and.right.slash")
            if model.bluetooth == .unauthorized, let url = URL(string: UIApplication.openSettingsURLString) {
                Link("Apri Impostazioni", destination: url).buttonStyle(.bordered).controlSize(.large)
            }
        }
        .cardStyle()
    }

    private func backupBanner(_ error: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Backup non riuscito", systemImage: "exclamationmark.triangle").font(.headline)
            Text(error).foregroundStyle(.secondary)
            Button("Apri Profilo") { model.tab = .profile }.buttonStyle(.bordered).controlSize(.large)
        }
        .cardStyle()
    }

    #if targetEnvironment(simulator)
    private var simulatorControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Solo simulatore").font(.footnote).foregroundStyle(.secondary)
            Button("Simula pesata completa") { model.simulateWeighing(kg: 70.0, impedance: 500) }
            Button("Simula solo peso") { model.simulateWeighing(kg: 78.6, impedance: nil) }
            Button("Simula un'altra persona") { model.simulateWeighing(kg: 58.3, impedance: 610) }
            if model.weighings.isEmpty { Button("Carica storico di esempio") { model.seedHistory() } }
        }
        .cardStyle()
    }
    #endif
}

struct MetricsGrid: View {
    let weighing: Weighing
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        // Due colonne in verticale, di più quando c'è spazio, una sola con i caratteri molto grandi.
        LazyVGrid(columns: [GridItem(.adaptive(minimum: size.isAccessibilitySize ? 300 : 150), spacing: 12)], spacing: 12) {
            tile("BMI", weighing.bmi.text(), "", "figure")
            if let m = weighing.metrics {
                tile("Grasso", m.bodyFatPct.text(), "%", "circle.lefthalf.filled")
                tile("Muscolo", m.musclePct.text(), "%", "figure.strengthtraining.traditional")
                tile("Acqua", m.waterPct.text(), "%", "drop")
                if let lean = weighing.leanMassKg { tile("Massa magra", lean.text(), "kg", "figure.walk") }
                tile("Massa ossea", m.boneMassKg.text(), "kg", "figure.stand")
                tile("Grasso viscerale", m.visceralFatPct.text(), "%", "circle.dotted")
                tile("Metabolismo", m.bmrKcal.formatted(), "kcal", "flame")
                tile("Età corporea", m.bodyAge.formatted(), String(localized: "anni"), "hourglass")
            }
        }
        if weighing.metrics == nil {
            Text("Solo peso: per la composizione corporea sali a piedi nudi e resta fermo fino alla fine.")
                .font(.footnote).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func tile(_ title: LocalizedStringKey, _ value: String, _ unit: String, _ symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: symbol).font(.subheadline).foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value).font(.system(.title, design: .rounded, weight: .semibold))
                Text(unit).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .cardStyle()
        .accessibilityElement(children: .combine)
    }
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
