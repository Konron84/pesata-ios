// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Trasforma il flusso di pacchetti ripetuti in una sola misura per pesata.
public struct WeighingSession: Sendable {
    public enum State: Equatable, Sendable {
        case idle
        case measuring(Double)
        /// Peso bloccato, impedenza non ancora arrivata.
        case stable(Double)
        case finished(Double)
    }

    public struct Result: Equatable, Sendable {
        public let weightKg: Double
        public let impedance: Int?
        public let date: Date

        public init(weightKg: Double, impedance: Int?, date: Date) {
            self.weightKg = weightKg
            self.impedance = impedance
            self.date = date
        }
    }

    /// Silenzio radio dopo il quale la pesata è considerata conclusa.
    public static let gap: TimeInterval = 8
    /// Entro questo tempo, lo stesso identico peso è la stessa pesata.
    static let duplicateWindow: TimeInterval = 60
    static let minimumWeightKg = 10.0

    public private(set) var state: State = .idle
    private var lastSeen: Date?
    private var stableSince: Date?
    private var lastResult: Result?

    public init() {}

    public mutating func ingest(_ frame: ScaleFrame, at now: Date) -> Result? {
        // Se il timer non è scattato in tempo, chiude prima la pesata precedente.
        let closed = tick(at: now)
        lastSeen = now
        guard !frame.isOverloaded else { return closed }

        if !frame.isStable {
            state = .measuring(frame.weightKg)
            stableSince = nil
            return closed
        }
        if case .finished = state { return closed }
        guard frame.weightKg >= Self.minimumWeightKg else { return closed }

        if frame.hasBodyComposition {
            return finish(weightKg: frame.weightKg, impedance: frame.impedance, date: now) ?? closed
        }
        state = .stable(frame.weightKg)
        if stableSince == nil { stableSince = now }
        return closed
    }

    /// Da chiamare periodicamente: se la bilancia si è spenta senza impedenza,
    /// restituisce la misura di solo peso.
    public mutating func tick(at now: Date) -> Result? {
        guard let lastSeen, now.timeIntervalSince(lastSeen) > Self.gap else { return nil }
        let result = acceptWeightOnly()
        state = .idle
        stableSince = nil
        self.lastSeen = nil
        return result
    }

    /// Chiude subito la pesata con il solo peso, senza attendere l'impedenza.
    public mutating func acceptWeightOnly() -> Result? {
        guard case .stable(let weight) = state, let date = stableSince else { return nil }
        return finish(weightKg: weight, impedance: nil, date: date)
    }

    private mutating func finish(weightKg: Double, impedance: Int?, date: Date) -> Result? {
        state = .finished(weightKg)
        if let last = lastResult,
           abs(last.weightKg - weightKg) < 0.001,
           date.timeIntervalSince(last.date) < Self.duplicateWindow,
           last.impedance != nil || impedance == nil {
            return nil
        }
        let result = Result(weightKg: weightKg, impedance: impedance, date: date)
        lastResult = result
        return result
    }
}
