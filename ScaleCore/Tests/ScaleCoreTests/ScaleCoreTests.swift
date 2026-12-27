// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import XCTest
@testable import ScaleCore

private func frame(weight: Int, impedance: Int = 0xFFFF, status: UInt8, mode: UInt8 = 0x21) -> ScaleFrame {
    var b: [UInt8] = [0x02, 0xA1, 0x09, 0xFF, UInt8(weight >> 8), UInt8(weight & 0xFF),
                      UInt8(impedance >> 8), UInt8(impedance & 0xFF), status, 0xFF, 0xFF, mode]
    b.append(b.reduce(0, &+))
    b.append(0xAA)
    return ScaleFrame(manufacturerData: Data(b))!
}

final class ScaleFrameTests: XCTestCase {
    let reference: [UInt8] = [0x02, 0xA1, 0x09, 0xFF, 0x03, 0x27, 0x02, 0x99, 0x86, 0xFF, 0xFF, 0x21, 0x15, 0xAA]

    func testRealReferenceFrame() throws {
        let f = try XCTUnwrap(ScaleFrame(manufacturerData: Data(reference)))
        XCTAssertEqual(f.weightKg, 80.7, accuracy: 1e-9)
        XCTAssertEqual(f.impedance, 665)
        XCTAssertTrue(f.hasBodyComposition)
    }

    func testRejectsCorruptedOrForeignFrames() {
        for i in reference.indices {
            var bad = reference
            bad[i] ^= 0x10
            XCTAssertNil(ScaleFrame(manufacturerData: Data(bad)), "byte \(i)")
        }
        XCTAssertNil(ScaleFrame(manufacturerData: Data()))
        XCTAssertNil(ScaleFrame(manufacturerData: Data(reference.dropLast())))
    }

    func testWorksOnDataSlices() {
        let slice = Data([0, 0] + reference).dropFirst(2)
        XCTAssertNotNil(ScaleFrame(manufacturerData: slice))
    }

    func testStatesAndPrecision() {
        XCTAssertFalse(frame(weight: 807, status: 0x80).isStable)
        XCTAssertTrue(frame(weight: 807, status: 0x82).isStable)
        XCTAssertFalse(frame(weight: 807, status: 0x82).hasBodyComposition)
        XCTAssertFalse(frame(weight: 807, status: 0x86).hasBodyComposition, "senza impedenza")
        XCTAssertEqual(frame(weight: 8073, status: 0x82, mode: 0x22).weightKg, 80.73, accuracy: 1e-9)
    }
}

final class BodyMetricsTests: XCTestCase {
    func testReferenceVector() {
        let m = BodyMetrics(weightKg: 80.7, impedance: 665, heightCm: 175, age: 55, sex: .male)
        XCTAssertEqual(m.bodyFatPct, 23.286245353, accuracy: 1e-6)
        XCTAssertEqual(m.waterPct, 56.001040892, accuracy: 1e-6)
        XCTAssertEqual(m.musclePct, 38.730855019, accuracy: 1e-6)
        XCTAssertEqual(m.boneMassKg, 2.856424008, accuracy: 1e-6)
        XCTAssertEqual(m.visceralFatPct, 10.478810409, accuracy: 1e-6)
        XCTAssertEqual(m.bodyAge, 67)
        XCTAssertEqual(m.bmrKcal, 1673)
    }

    // Valori attesi generati con tools/yohealth_calc.py del repository di riferimento.
    func testAgainstReferenceImplementation() throws {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "vectors", withExtension: "json"))
        let rows = try JSONDecoder().decode([[Double]].self, from: Data(contentsOf: url))
        XCTAssertGreaterThan(rows.count, 500)
        for r in rows {
            let m = BodyMetrics(weightKg: r[0], impedance: Int(r[1]), heightCm: r[2], age: Int(r[3]),
                                sex: r[4] == 1 ? .male : .female)
            let got = [m.bodyFatPct, m.waterPct, m.musclePct, m.boneMassKg, m.visceralFatPct,
                       Double(m.bodyAge), Double(m.bmrKcal)]
            for (g, e) in zip(got, r[5...]) { XCTAssertEqual(g, e, accuracy: 1e-6, "\(r)") }
        }
    }

    func testAgeChangesOnBirthday() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Europe/Rome")!
        func d(_ y: Int, _ m: Int, _ day: Int) -> Date { cal.date(from: .init(year: y, month: m, day: day))! }
        let p = Profile(sex: .male, birthDate: d(1990, 6, 15), heightCm: 180)
        XCTAssertEqual(p.age(at: d(2026, 6, 14), calendar: cal), 35)
        XCTAssertEqual(p.age(at: d(2026, 6, 15), calendar: cal), 36)
    }
}

final class WeighingSessionTests: XCTestCase {
    let t0 = Date(timeIntervalSince1970: 1_800_000_000)
    func t(_ s: Double) -> Date { t0.addingTimeInterval(s) }

    func testFullWeighingEmitsOnce() {
        var s = WeighingSession()
        XCTAssertNil(s.ingest(frame(weight: 500, status: 0x80), at: t(0)))
        XCTAssertNil(s.ingest(frame(weight: 807, status: 0x82), at: t(2)))
        XCTAssertEqual(s.state, .stable(80.7))
        let r = s.ingest(frame(weight: 807, impedance: 665, status: 0x86), at: t(5))
        XCTAssertEqual(r?.impedance, 665)
        XCTAssertNil(s.ingest(frame(weight: 807, impedance: 665, status: 0x86), at: t(6)))
        XCTAssertNil(s.tick(at: t(30)))
        XCTAssertEqual(s.state, .idle)
        // Pacchetto residuo dopo il silenzio: non è una nuova pesata.
        XCTAssertNil(s.ingest(frame(weight: 807, impedance: 665, status: 0x86), at: t(31)))
    }

    func testWeightOnlyIsEmittedWhenScaleGoesSilent() {
        var s = WeighingSession()
        _ = s.ingest(frame(weight: 807, status: 0x82), at: t(0))
        XCTAssertNil(s.tick(at: t(7)))
        let r = s.tick(at: t(9))
        XCTAssertEqual(r?.weightKg, 80.7)
        XCTAssertNil(r?.impedance)
        XCTAssertEqual(r?.date, t(0))
        XCTAssertNil(s.tick(at: t(20)))
    }

    func testSteppingOffWithoutLockSavesNothing() {
        var s = WeighingSession()
        _ = s.ingest(frame(weight: 807, status: 0x80), at: t(0))
        XCTAssertNil(s.tick(at: t(20)))
    }

    func testSecondPersonRightAfter() {
        var s = WeighingSession()
        XCTAssertNotNil(s.ingest(frame(weight: 807, impedance: 665, status: 0x86), at: t(0)))
        XCTAssertNil(s.ingest(frame(weight: 300, status: 0x80), at: t(3)))
        XCTAssertNotNil(s.ingest(frame(weight: 600, impedance: 500, status: 0x86), at: t(7)))
    }

    func testOverloadAndTinyWeightsAreIgnored() {
        var s = WeighingSession()
        XCTAssertNil(s.ingest(frame(weight: 1900, impedance: 500, status: 0x87), at: t(0)))
        XCTAssertNil(s.ingest(frame(weight: 30, status: 0x82), at: t(1)))
        XCTAssertNil(s.tick(at: t(20)))
    }

    /// Stesso pacchetto ricevuto di nuovo dopo un riavvio dell'app.
    func testSameWeighingAfterRelaunchIsARepeat() throws {
        let real = try XCTUnwrap(ScaleFrame(manufacturerData: Data(
            [0x02, 0xA1, 0x09, 0xFF, 0x03, 0x27, 0x02, 0x99, 0x86, 0xFF, 0xFF, 0x21, 0x15, 0xAA])))
        let p = Profile(sex: .male, birthDate: t(-40 * 365.25 * 86400), heightCm: 175)
        func weigh(_ f: ScaleFrame, _ s: Double) throws -> Weighing {
            var fresh = WeighingSession()
            return Weighing(result: try XCTUnwrap(fresh.ingest(f, at: t(s))), profile: p)
        }
        let saved = try weigh(real, 0)
        XCTAssertEqual(saved.weightKg, 80.7)
        XCTAssertEqual(saved.impedance, 665)
        XCTAssertTrue(try weigh(real, 15).isRepeat(of: saved))
        XCTAssertFalse(try weigh(real, 300).isRepeat(of: saved), "pesata successiva")
        XCTAssertFalse(try weigh(frame(weight: 808, impedance: 665, status: 0x86), 15).isRepeat(of: saved))
    }

    func testLateCompositionCompletesWeightOnly() throws {
        var s = WeighingSession()
        let p = Profile(sex: .male, birthDate: t(-40 * 365.25 * 86400), heightCm: 175)
        _ = s.ingest(frame(weight: 807, status: 0x82), at: t(0))
        let first = Weighing(result: try XCTUnwrap(s.acceptWeightOnly()), profile: p)
        _ = s.tick(at: t(20))
        let second = Weighing(result: try XCTUnwrap(
            s.ingest(frame(weight: 807, impedance: 665, status: 0x86), at: t(21))), profile: p)
        let merged = try XCTUnwrap(first.completed(by: second))
        XCTAssertEqual(merged.id, first.id)
        XCTAssertEqual(merged.revision, 2)
        XCTAssertNotNil(merged.metrics)
        XCTAssertEqual(try JSONDecoder().decode(Weighing.self, from: JSONEncoder().encode(merged)), merged)
    }
}
