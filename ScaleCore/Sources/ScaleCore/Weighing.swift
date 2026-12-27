// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

public struct Weighing: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public let date: Date
    public let weightKg: Double
    public let bmi: Double
    public private(set) var impedance: Int?
    public private(set) var metrics: BodyMetrics?
    /// Cresce a ogni modifica: diventa la "sync version" in Apple Salute.
    public private(set) var revision = 1
    /// Ultima revisione scritta in Apple Salute.
    public var syncedRevision: Int?

    public var needsSync: Bool { syncedRevision != revision }
    /// Coerente con la percentuale di grasso mostrata.
    public var leanMassKg: Double? { metrics.map { weightKg * (1 - $0.bodyFatPct / 100) } }

    public init(result: WeighingSession.Result, profile: Profile, id: UUID = UUID()) {
        self.id = id
        date = result.date
        weightKg = result.weightKg
        bmi = profile.bmi(weightKg: result.weightKg)
        impedance = result.impedance
        metrics = result.impedance.map {
            BodyMetrics(weightKg: result.weightKg, impedance: $0, profile: profile, date: result.date)
        }
    }

    /// La bilancia ripete il risultato per una quindicina di secondi: se l'app viene riavviata
    /// nel frattempo, la stessa pesata arriva di nuovo.
    public func isRepeat(of saved: Weighing) -> Bool {
        abs(weightKg - saved.weightKg) < 0.001
            && (0..<60).contains(date.timeIntervalSince(saved.date))
            && (saved.metrics != nil || metrics == nil)
    }

    /// Una misura completa arrivata poco dopo il solo peso completa quella esistente.
    public func completed(by newer: Weighing) -> Weighing? {
        guard metrics == nil, newer.metrics != nil,
              abs(weightKg - newer.weightKg) < 0.001,
              (0..<60).contains(newer.date.timeIntervalSince(date))
        else { return nil }
        var copy = self
        copy.impedance = newer.impedance
        copy.metrics = newer.metrics
        copy.revision += 1
        return copy
    }
}
