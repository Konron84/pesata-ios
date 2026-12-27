// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Registrazione Bluetooth avviata a mano, da allegare a una segnalazione pubblica.
/// Niente date né identificativi: solo secondi dall'avvio e una lettera per dispositivo.
public struct CaptureLog: Sendable {
    public static let maxLines = 600
    public static let minRSSI = -85

    private let start: Date
    private var labels: [UUID: String] = [:]
    private var last: [UUID: (payload: String, date: Date)] = [:]
    public private(set) var lines: [String] = []

    public init(start: Date) { self.start = start }

    public var isFull: Bool { lines.count >= Self.maxLines }
    public var deviceCount: Int { labels.count }

    public mutating func add(device: UUID, name: String?, manufacturerData: Data?, serviceData: [String: Data],
                             services: [String], connectable: Bool?, rssi: Int, at date: Date) {
        guard !isFull, rssi >= Self.minRSSI, rssi < 0 else { return }
        // 0x004C è Apple: telefoni, cuffie e orologi vicini, mai una bilancia.
        if let m = manufacturerData, m.starts(with: [0x4C, 0x00]) { return }
        guard manufacturerData != nil || !serviceData.isEmpty else { return }

        let payload = "mfg=\(manufacturerData.map(Self.hex) ?? "-")"
            + serviceData.sorted { $0.key < $1.key }.map { " svc[\($0.key)]=\(Self.hex($0.value))" }.joined()
        if let previous = last[device], previous.payload == payload, date.timeIntervalSince(previous.date) < 5 { return }
        last[device] = (payload, date)

        let label = labels[device] ?? "D\(labels.count + 1)"
        labels[device] = label
        let time = String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), date.timeIntervalSince(start))
        let cleanName = (name ?? "-").components(separatedBy: .newlines).joined(separator: " ")
        lines.append("\(time)s | \(label) | \(cleanName) | \(payload) | uuid=\(services.sorted().joined(separator: ","))"
            + " | conn=\(connectable.map { $0 ? "1" : "0" } ?? "?") | \(rssi)dBm")
    }

    public func report(app: String, system: String) -> String {
        (["Pesata \(app), iOS \(system)", "secondi | dispositivo | nome | dati | servizi | connettibile | segnale"] + lines)
            .joined(separator: "\n")
    }

    private static func hex(_ data: Data) -> String { data.map { String(format: "%02X", $0) }.joined() }
}
