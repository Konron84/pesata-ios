// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import XCTest
@testable import ScaleCore

final class BackupAndTrendTests: XCTestCase {
    private let profile = Profile(sex: .male, birthDate: Date(timeIntervalSinceReferenceDate: -500_000_000), heightCm: 175)
    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000.123456)
    private func day(_ n: Double) -> Date { start.addingTimeInterval(n * 86400) }
    private func weighing(_ kg: Double, day n: Double, z: Int? = 550, id: UUID = UUID()) -> Weighing {
        Weighing(result: .init(weightKg: kg, impedance: z, date: day(n)), profile: profile, id: id)
    }

    // MARK: Backup

    func testRestoreIntoEmptyAppIsLossless() throws {
        var a = weighing(80, day: 1), b = weighing(81, day: 0, z: nil)
        a.syncedRevision = 1; b.syncedRevision = 1
        let backup = try WeighingBackup.decode(WeighingBackup(weighings: [a, b]).encoded())
        let (restored, added) = backup.merged(into: [])
        XCTAssertEqual(added, 2)
        XCTAssertTrue(restored.allSatisfy(\.needsSync), "vanno riscritte in Salute")
        a.syncedRevision = nil; b.syncedRevision = nil
        XCTAssertEqual(restored, [a, b])
    }

    func testRestoringTwiceAddsNothingAndKeepsHealthState() throws {
        var a = weighing(80, day: 1)
        a.syncedRevision = 1
        let (result, added) = WeighingBackup(weighings: [a]).merged(into: [a])
        XCTAssertEqual(added, 0)
        XCTAssertEqual(result, [a])
    }

    func testMergeKeepsNewLocalWeighingsInOrder() {
        let old = weighing(80, day: 0), middle = weighing(81, day: 1), new = weighing(82, day: 2)
        let (result, added) = WeighingBackup(weighings: [middle, old]).merged(into: [new, old])
        XCTAssertEqual(added, 1)
        XCTAssertEqual(result.map(\.id), [new.id, middle.id, old.id])
    }

    func testSameMeasurementWithAnotherIDIsNotDuplicated() {
        XCTAssertEqual(WeighingBackup(weighings: [weighing(80, day: 0)]).merged(into: [weighing(80, day: 0)]).added, 0)
    }

    func testHigherRevisionWins() throws {
        let id = UUID()
        let partial = weighing(80, day: 0, z: nil, id: id)
        let full = try XCTUnwrap(partial.completed(by: weighing(80, day: 0)))
        XCTAssertEqual(WeighingBackup(weighings: [full]).merged(into: [partial]).weighings, [full])
        XCTAssertEqual(WeighingBackup(weighings: [partial]).merged(into: [full]).weighings, [full])
    }

    func testForeignDamagedAndNewerFilesAreRejected() {
        for text in ["", "ciao", "[]", "{\"version\":1}"] {
            XCTAssertThrowsError(try WeighingBackup.decode(Data(text.utf8))) {
                guard case WeighingBackup.BackupError.unreadable = $0 else { return XCTFail("\($0)") }
            }
        }
        XCTAssertThrowsError(try WeighingBackup.decode(Data("{\"version\":2}".utf8))) {
            guard case WeighingBackup.BackupError.newerVersion = $0 else { return XCTFail("\($0)") }
        }
    }

    // MARK: Tendenza

    private func trend(_ values: [(Double, Double)], bandwidth: Double = 14) -> Trend {
        Trend(values.map { .init(date: day($0.0), value: $0.1) }, bandwidthDays: bandwidth)
    }

    func testTrendOfNothingAndOfConstant() throws {
        XCTAssertNil(trend([]).value(at: start))
        let flat = trend((0..<20).map { (Double($0) * 5, 80) })
        for p in flat.curve(from: day(0), to: day(95)) { XCTAssertEqual(p.value, 80, accuracy: 1e-9) }
    }

    func testTrendDampsNoiseButFollowsSteadyChange() throws {
        let noisy = trend((0..<90).map { (i: Int) -> (Double, Double) in
            let noise: Double = i % 2 == 0 ? 1 : -1
            return (Double(i), 85 - Double(i) * 0.05 + noise)
        })
        for d in stride(from: 20.0, through: 70, by: 5) {
            XCTAssertEqual(try XCTUnwrap(noisy.value(at: day(d))), 85 - d * 0.05, accuracy: 0.15)
        }
    }

    /// Pesate rade con sbalzi e una lunga pausa: nessuno spigolo e nessun valore inventato.
    func testCurveIsSmoothAndBoundedOnSparseData() {
        let values: [(Double, Double)] = [(0, 80), (9, 78), (200, 77.5), (201, 76), (205, 77), (240, 79), (330, 76), (620, 81), (940, 83)]
        let curve = trend(values, bandwidth: 90).curve(from: day(0), to: day(940))
        XCTAssertEqual(curve.count, 81)
        XCTAssertTrue(curve.allSatisfy { (75.5...83.5).contains($0.value) })
        let steps = zip(curve, curve.dropFirst()).map { $1.value - $0.value }
        let bends = zip(steps, steps.dropFirst()).map { abs($1 - $0) }
        XCTAssertLessThan(bends.max() ?? 1, 0.12)
    }

    func testVeryLongGapStaysFinite() throws {
        let v = try XCTUnwrap(trend([(0, 80), (4000, 70)], bandwidth: 7).value(at: day(1900)))
        XCTAssertTrue((70...80).contains(v))
    }

    func testSameDayWeighingsCountAsTheirMean() {
        let noon = Calendar.current.startOfDay(for: start).addingTimeInterval(12 * 3600)
        let t = Trend([.init(date: noon, value: 80), .init(date: noon + 60, value: 78)], bandwidthDays: 14)
        XCTAssertEqual(t.days, [.init(date: noon + 60, value: 79)])
    }
}
