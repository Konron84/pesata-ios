// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Curva morbida dell'andamento: a ogni data una retta pesata (nucleo gaussiano) sulle misure vicine,
/// prima e dopo. Le pesate rade e irregolari non la fanno spigolosa.
public struct Trend: Sendable {
    public struct Point: Equatable, Sendable {
        public let date: Date
        public let value: Double
        public init(date: Date, value: Double) {
            self.date = date
            self.value = value
        }
    }

    /// Un punto per giorno: più misure nello stesso giorno contano come la loro media.
    public let days: [Point]
    public let bandwidthDays: Double

    /// `points` in ordine di data. Con `bandwidthDays` più grande la curva è più approssimata.
    public init(_ points: [Point], bandwidthDays: Double, calendar: Calendar = .current) {
        var days: [(date: Date, sum: Double, count: Double)] = []
        for p in points {
            if let last = days.last, calendar.isDate(last.date, inSameDayAs: p.date) {
                days[days.count - 1] = (p.date, last.sum + p.value, last.count + 1)
            } else {
                days.append((p.date, p.value, 1))
            }
        }
        self.days = days.map { Point(date: $0.date, value: $0.sum / $0.count) }
        self.bandwidthDays = bandwidthDays
    }

    public func value(at date: Date) -> Double? {
        guard !days.isEmpty else { return nil }
        let offsets = days.map { $0.date.timeIntervalSince(date) / 86400 / bandwidthDays }
        // Il punto più vicino pesa sempre 1: anche in una lunga pausa i pesi non si annullano.
        let nearest = offsets.map { $0 * $0 }.min() ?? 0
        var s0 = 0.0, s1 = 0.0, s2 = 0.0, t0 = 0.0, t1 = 0.0
        for (x, day) in zip(offsets, days) {
            let w = exp((nearest - x * x) / 2)
            s0 += w; s1 += w * x; s2 += w * x * x
            t0 += w * day.value; t1 += w * x * day.value
        }
        let mean = t0 / s0, center = s1 / s0
        // Il termine fisso smorza la pendenza quando le misure sono poche.
        let slope = (t1 / s0 - center * mean) / (s2 / s0 - center * center + 0.1)
        return mean - slope * center
    }

    /// Curva campionata fitta, pronta da disegnare.
    public func curve(from: Date, to: Date, steps: Int = 80) -> [Point] {
        let span = to.timeIntervalSince(from)
        guard span > 0, steps > 0 else { return [] }
        return (0...steps).compactMap { i in
            let date = from.addingTimeInterval(span * Double(i) / Double(steps))
            return value(at: date).map { Point(date: date, value: $0) }
        }
    }
}
