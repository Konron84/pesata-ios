// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import XCTest
@testable import ScaleCore

final class CaptureLogTests: XCTestCase {
    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private let a = UUID(), b = UUID()

    private func add(_ log: inout CaptureLog, _ device: UUID, _ bytes: [UInt8]?, name: String? = "Bilancia",
                     service: [String: Data] = [:], rssi: Int = -60, at t: Double = 0) {
        log.add(device: device, name: name, manufacturerData: bytes.map { Data($0) }, serviceData: service,
                services: ["181D"], connectable: false, rssi: rssi, at: start.addingTimeInterval(t))
    }

    func testRecordsUnknownScalesWithoutDatesOrIdentifiers() {
        var log = CaptureLog(start: start)
        add(&log, a, [0xAC, 0x02, 0x01], at: 1.25)
        add(&log, b, nil, service: ["181D": Data([0x02, 0x10])], at: 2)
        XCTAssertEqual(log.lines, ["1.2s | D1 | Bilancia | mfg=AC0201 | uuid=181D | conn=0 | -60dBm",
                                   "2.0s | D2 | Bilancia | mfg=- svc[181D]=0210 | uuid=181D | conn=0 | -60dBm"])
        let report = log.report(app: "0.2", system: "18.0")
        XCTAssertFalse(report.contains(a.uuidString))
        XCTAssertFalse(report.contains("2026"))
    }

    func testSkipsAppleFarAndEmptyAdvertisements() {
        var log = CaptureLog(start: start)
        add(&log, a, [0x4C, 0x00, 0x10])
        add(&log, a, [0x01, 0x02], rssi: -95)
        add(&log, a, [0x01, 0x02], rssi: 127)
        add(&log, a, nil)
        XCTAssertTrue(log.lines.isEmpty)
        XCTAssertEqual(log.deviceCount, 0)
    }

    func testRepeatsAreThinnedButChangesAreKept() {
        var log = CaptureLog(start: start)
        for i in 0..<40 { add(&log, a, [1, 2], at: Double(i) * 0.1) }
        XCTAssertEqual(log.lines.count, 1)
        add(&log, a, [1, 3], at: 4.1)
        XCTAssertEqual(log.lines.count, 2)
    }

    func testStopsWhenFullAndKeepsOneLinePerPacket() {
        var log = CaptureLog(start: start)
        add(&log, a, [9], name: "x\ny")
        XCTAssertEqual(log.lines[0].components(separatedBy: "\n").count, 1)
        for i in 0..<2000 { add(&log, a, [UInt8(i % 256), UInt8(i / 256)], at: Double(i)) }
        XCTAssertTrue(log.isFull)
        XCTAssertEqual(log.lines.count, CaptureLog.maxLines)
    }
}
