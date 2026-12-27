// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Registro locale degli ultimi pacchetti della bilancia, per la diagnostica via USB.
/// Una riga quando il pacchetto cambia, altrimenti al massimo una ogni due secondi.
struct PacketLog {
    static let fileURL = URL.applicationSupportDirectory.appending(path: "packets.log")
    private static let maxLines = 1000

    private var lines: [String]
    private var last: (data: Data, date: Date)?

    init() {
        let text = (try? String(contentsOf: Self.fileURL, encoding: .utf8)) ?? ""
        lines = text.split(separator: "\n").map(String.init)
    }

    mutating func add(_ p: ScaleScanner.Packet) {
        if let last, last.data == p.data, p.date.timeIntervalSince(last.date) < 2 { return }
        last = (p.data, p.date)
        let hex = p.data.map { String(format: "%02X", $0) }.joined()
        lines.append([p.date.formatted(.iso8601.year().month().day().time(includingFractionalSeconds: true)), hex,
                      p.frame == nil ? "sconosciuto" : "ok", "\(p.rssi) dBm", p.name ?? "-",
                      "connettibile=\(p.connectable.map(String.init) ?? "?")",
                      "servizi=[\(p.services.joined(separator: ","))]", p.otherFields].joined(separator: " | "))
        lines = lines.suffix(Self.maxLines)
        try? FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
        try? (lines.joined(separator: "\n") + "\n")
            .write(to: Self.fileURL, atomically: true, encoding: .utf8)
    }
}
