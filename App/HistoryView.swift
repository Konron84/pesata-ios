// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import Charts
import ScaleCore
import SwiftUI

struct HistoryView: View {
    enum Metric: CaseIterable, Identifiable {
        case weight, fat, muscle, water
        var id: Self { self }
        var name: String {
            switch self {
            case .weight: String(localized: "Peso")
            case .fat: String(localized: "Grasso")
            case .muscle: String(localized: "Muscolo")
            case .water: String(localized: "Acqua")
            }
        }
        var unit: String { self == .weight ? "kg" : "%" }
        func value(_ w: Weighing) -> Double? {
            switch self {
            case .weight: w.weightKg
            case .fat: w.metrics?.bodyFatPct
            case .muscle: w.metrics?.musclePct
            case .water: w.metrics?.waterPct
            }
        }
    }

    enum Range: CaseIterable, Identifiable {
        case month, quarter, year, all
        var id: Self { self }
        var name: String {
            switch self {
            case .month: String(localized: "1 mese")
            case .quarter: String(localized: "3 mesi")
            case .year: String(localized: "1 anno")
            case .all: String(localized: "Tutto")
            }
        }
        var days: Double? {
            switch self {
            case .month: 30
            case .quarter: 90
            case .year: 365
            case .all: nil
            }
        }
    }

    struct Point: Identifiable {
        let id: UUID
        let date: Date
        let value: Double
    }

    @Environment(AppModel.self) private var model
    @State private var metric = Metric.weight
    @State private var range = Range.quarter
    @State private var selectedDate: Date?
    @State private var deleting: UUID?
    @Environment(\.dynamicTypeSize) private var size
    @ScaledMetric private var chartHeight = 210.0

    var body: some View {
        NavigationStack {
            Group {
                if model.weighings.isEmpty {
                    ContentUnavailableView("Nessuna pesata", systemImage: "chart.xyaxis.line",
                                           description: Text("Dopo la prima pesata troverai qui il tuo andamento."))
                } else {
                    list
                }
            }
            .navigationTitle("Andamento")
            .navigationDestination(for: UUID.self) { DetailView(id: $0) }
        }
    }

    private var list: some View {
        List {
            Section {
                VStack(spacing: 14) {
                    // Il controllo segmentato non ingrandisce il testo: con i caratteri molto grandi serve un menu.
                    if size.isAccessibilitySize {
                        VStack(alignment: .leading) { pickers }.pickerStyle(.menu).buttonStyle(.borderless)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        pickers.pickerStyle(.segmented)
                    }
                    chart
                }
                .padding(.vertical, 6)
            }
            Section("Pesate") {
                ForEach(model.weighings) { w in
                    NavigationLink(value: w.id) {
                        AdaptiveStack(spacing: 6) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(dayText(w.date))
                                Text(w.date.formatted(date: .omitted, time: .shortened))
                                    .font(.footnote).foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                            VStack(alignment: size.isAccessibilitySize ? .leading : .trailing, spacing: 2) {
                                Text("\(w.weightKg.text()) kg").fontWeight(.semibold).monospacedDigit()
                                if let fat = w.metrics?.bodyFatPct {
                                    Text("\(fat.text())% grasso").font(.footnote).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .swipeActions {
                        // Senza ruolo distruttivo: la riga sparisce solo dopo la conferma.
                        Button("Elimina", systemImage: "trash") { deleting = w.id }.tint(.red)
                    }
                    .deleteConfirmation(w, isPresented: .init(get: { deleting == w.id }, set: { if !$0 { deleting = nil } })) {
                        model.delete(w)
                    }
                }
            }
        }
    }

    @ViewBuilder private var pickers: some View {
        Picker("Periodo", selection: $range) { ForEach(Range.allCases) { Text($0.name).tag($0) } }
        Picker("Misura", selection: $metric) { ForEach(Metric.allCases) { Text($0.name).tag($0) } }
    }

    /// L'anno compare solo se non è quello in corso.
    private func dayText(_ date: Date) -> String {
        Calendar.current.isDate(date, equalTo: .now, toGranularity: .year)
            ? date.formatted(.dateTime.weekday(.abbreviated).day().month(.wide))
            : date.formatted(.dateTime.day().month(.wide).year())
    }

    private var from: Date { range.days.map { Date.now.addingTimeInterval(-$0 * 86400) } ?? .distantPast }

    /// Usa tutto lo storico, così ai bordi del periodo tiene conto anche di ciò che c'è fuori.
    /// Più lungo è il periodo mostrato, più la curva è approssimata.
    /// Con meno di tre giorni di pesate non direbbe nulla.
    private func trend(from first: Date, to last: Date) -> Trend? {
        let all = model.weighings.reversed().compactMap { w in
            metric.value(w).map { Trend.Point(date: w.date, value: $0) }
        }
        let trend = Trend(all, bandwidthDays: max(7, last.timeIntervalSince(first) / 86400 / 10))
        return trend.days.count { $0.date >= first } < 3 ? nil : trend
    }

    private var points: [Point] {
        let from = from
        return model.weighings.reversed().compactMap { w in
            guard w.date >= from, let v = metric.value(w) else { return nil }
            return Point(id: w.id, date: w.date, value: v)
        }
    }

    @ViewBuilder private var chart: some View {
        let points = points
        if let first = points.first, let last = points.last {
            let selected = selectedDate.flatMap { d in
                points.min { abs($0.date.timeIntervalSince(d)) < abs($1.date.timeIntervalSince(d)) }
            }
            let shown = selected ?? last
            let smooth = trend(from: first.date, to: last.date)
            let trend = smooth?.curve(from: first.date, to: last.date) ?? []
            let shownTrend = smooth?.value(at: shown.date)
            let values = points.map(\.value) + trend.map(\.value)
            let low = (values.min() ?? 0) - 1, high = (values.max() ?? 0) + 1

            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(shown.value.text()) \(metric.unit)")
                        .font(.system(.title, design: .rounded, weight: .semibold)).monospacedDigit()
                    Text(selected != nil || points.count < 2
                         ? shown.date.formatted(date: .long, time: .shortened)
                         : String(localized: "\((last.value - first.value).signed()) \(metric.unit) nel periodo"))
                        .font(.subheadline).foregroundStyle(.secondary)
                    if let shownTrend {
                        Text("Tendenza \(shownTrend.text()) \(metric.unit)")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                Chart {
                    ForEach(points) { p in
                        LineMark(x: .value("Data", p.date), y: .value(metric.name, p.value),
                                 series: .value("Serie", "Pesate"))
                            .lineStyle(.init(lineWidth: trend.isEmpty ? 2 : 1, lineCap: .round, lineJoin: .round))
                            .foregroundStyle(trend.isEmpty ? Color.brand : .secondary.opacity(0.45))
                            .accessibilityHidden(true)
                        PointMark(x: .value("Data", p.date), y: .value(metric.name, p.value))
                            .symbolSize(14).foregroundStyle(trend.isEmpty ? Color.brand : Color.secondary.opacity(0.7))
                            .accessibilityLabel(p.date.formatted(date: .long, time: .shortened))
                            .accessibilityValue("\(p.value.text()) \(metric.unit)")
                    }
                    ForEach(trend, id: \.date) { p in
                        LineMark(x: .value("Data", p.date), y: .value("Tendenza", p.value),
                                 series: .value("Serie", "Tendenza"))
                            .lineStyle(.init(lineWidth: 3, lineCap: .round, lineJoin: .round))
                            .foregroundStyle(Color.brand)
                            .accessibilityHidden(true)
                    }
                    if let selected {
                        RuleMark(x: .value("Data", selected.date))
                            .foregroundStyle(.secondary.opacity(0.5)).lineStyle(.init(lineWidth: 1))
                            .accessibilityHidden(true)
                    }
                    PointMark(x: .value("Data", shown.date), y: .value(metric.name, shown.value))
                        .symbolSize(80)
                        .foregroundStyle(trend.isEmpty ? Color.brand : .secondary)
                        .accessibilityHidden(true)
                }
                .chartYScale(domain: low...high)
                .chartXSelection(value: $selectedDate)
                .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) { value in
                    let span = last.date.timeIntervalSince(first.date)
                    // Troppo vicina al bordo destro l'etichetta verrebbe troncata.
                    if let date = value.as(Date.self), last.date.timeIntervalSince(date) >= span * 0.12 {
                        AxisValueLabel(format: span > 300 * 86400
                                       ? .dateTime.month(.abbreviated).year(.twoDigits)
                                       : .dateTime.day().month(.abbreviated))
                    }
                } }
                .chartYAxis { AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                    AxisGridLine().foregroundStyle(.secondary.opacity(0.2))
                    AxisValueLabel()
                } }
                .frame(height: min(chartHeight, 320))
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Grafico \(metric.name): da \(first.value.text()) a \(last.value.text()) \(metric.unit), dal \(first.date.formatted(date: .long, time: .omitted)) al \(last.date.formatted(date: .long, time: .omitted))")
                if !trend.isEmpty {
                    AdaptiveStack(spacing: 16) {
                        HStack(spacing: 6) {
                            Circle().fill(.secondary).frame(width: 6, height: 6)
                            Text("Pesate")
                        }
                        HStack(spacing: 6) {
                            Capsule().fill(Color.brand).frame(width: 16, height: 3)
                            Text("Tendenza")
                        }
                    }
                    .font(.footnote).foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                }
            }
        } else {
            Text("Nessun dato in questo periodo").foregroundStyle(.secondary).frame(height: min(chartHeight, 320))
        }
    }
}

extension View {
    /// L'eliminazione non si può annullare e tocca anche Apple Salute: va confermata.
    func deleteConfirmation(_ w: Weighing, isPresented: Binding<Bool>, delete: @escaping () -> Void) -> some View {
        confirmationDialog("Eliminare la pesata?", isPresented: isPresented, titleVisibility: .visible) {
            Button("Elimina", role: .destructive, action: delete)
        } message: {
            Text(w.syncedRevision == nil ? "Non potrai recuperarla."
                                         : "Verrà rimossa anche da Apple Salute e non potrai recuperarla.")
        }
    }
}

struct DetailView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var confirming = false
    @ScaledMetric(relativeTo: .largeTitle) private var weightSize = 52.0
    let id: UUID

    var body: some View {
        if let w = model.weighings.first(where: { $0.id == id }) {
            ScrollView {
                VStack(spacing: 16) {
                    Text("\(w.weightKg.text()) kg")
                        .font(.system(size: weightSize, weight: .semibold, design: .rounded))
                        .minimumScaleFactor(0.5).lineLimit(1).padding(.vertical, 8)
                    MetricsGrid(weighing: w)
                    Button("Elimina pesata", role: .destructive) { confirming = true }
                        .buttonStyle(.bordered).controlSize(.large).tint(.red)
                        .deleteConfirmation(w, isPresented: $confirming) {
                            dismiss()
                            model.delete(w)
                        }
                        .padding(.top, 8)
                }
                .padding(16)
            }
            .background(Color.page)
            .navigationTitle(w.date.formatted(date: .abbreviated, time: .shortened))
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
