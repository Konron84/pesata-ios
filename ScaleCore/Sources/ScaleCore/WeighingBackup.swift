// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Contenuto del file di backup.
public struct WeighingBackup: Codable, Sendable {
    public enum BackupError: LocalizedError {
        case unreadable, newerVersion
        public var errorDescription: String? {
            switch self {
            case .unreadable: String(localized: "Il file non è un backup di Pesata leggibile.")
            case .newerVersion: String(localized: "Il backup è stato creato da una versione più recente di Pesata.")
            }
        }
    }

    public static let currentVersion = 1
    public let version: Int
    public let createdAt: Date
    public let weighings: [Weighing]

    public init(weighings: [Weighing], createdAt: Date = .now) {
        version = Self.currentVersion
        self.createdAt = createdAt
        // Lo stato di Salute vale solo per questa installazione.
        self.weighings = weighings.map(\.unsynced)
    }

    public func encoded() throws -> Data { try JSONEncoder().encode(self) }

    public static func decode(_ data: Data) throws -> WeighingBackup {
        struct Header: Decodable { let version: Int }
        guard let header = try? JSONDecoder().decode(Header.self, from: data) else { throw BackupError.unreadable }
        guard header.version <= currentVersion else { throw BackupError.newerVersion }
        guard let backup = try? JSONDecoder().decode(Self.self, from: data) else { throw BackupError.unreadable }
        return backup
    }

    /// Aggiunge a `current` solo ciò che manca, dalla più recente alla più vecchia.
    /// Di una pesata già presente vince la revisione più alta.
    public func merged(into current: [Weighing]) -> (weighings: [Weighing], added: Int) {
        var result = current
        var added = 0
        for w in weighings.map(\.unsynced) {
            if let i = result.firstIndex(where: { $0.id == w.id }) {
                if w.revision > result[i].revision { result[i] = w }
            } else if !result.contains(where: {
                abs($0.date.timeIntervalSince(w.date)) < 1 && abs($0.weightKg - w.weightKg) < 0.001
            }) {
                result.append(w)
                added += 1
            }
        }
        return (result.sorted { $0.date > $1.date }, added)
    }
}

private extension Weighing {
    var unsynced: Weighing {
        var copy = self
        copy.syncedRevision = nil
        return copy
    }
}
