// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import XCTest
@testable import ScaleCore

final class ReportLinkTests: XCTestCase {
    private func fields(_ url: URL?) throws -> [String: String] {
        let items = try XCTUnwrap(URLComponents(url: XCTUnwrap(url), resolvingAgainstBaseURL: false)?.queryItems)
        return Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0.value ?? "") })
    }

    func testFieldsSurviveSpecialCharacters() throws {
        let notes = "Peso + grasso & acqua = 100%?\nè così #1"
        let url = ReportLink.test(scale: "Marca & C. X+1", outcome: .wrongValues, device: "iPhone14,5, iOS 27.3", notes: notes)
        let f = try fields(url)
        XCTAssertEqual(f["template"], "bilancia.yml")
        XCTAssertEqual(f["scale"], "Marca & C. X+1")
        XCTAssertEqual(f["result"], "Valori sbagliati / Wrong values")
        XCTAssertEqual(f["title"], "[Test] Marca & C. X+1: Wrong values")
        XCTAssertEqual(f["notes"], notes)
        XCTAssertFalse(try XCTUnwrap(url).absoluteString.contains("+"), "GitHub leggerebbe il + come spazio")
    }

    func testLongTextIsShortenedToFit() throws {
        let url = try XCTUnwrap(ReportLink.suggestion(String(repeating: "è🙂 ", count: 5000), device: "iPhone"))
        XCTAssertLessThan(url.absoluteString.count, 7000)
        XCTAssertTrue(try XCTUnwrap(fields(url)["idea"]).hasSuffix("iPhone"))
    }

    /// Le voci dell'app devono coincidere con quelle del modulo su GitHub.
    func testOutcomesMatchTheIssueForm() throws {
        let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../..")
        let form = try String(contentsOf: root.appending(path: ".github/ISSUE_TEMPLATE/bilancia.yml"), encoding: .utf8)
        for o in ReportLink.Outcome.allCases { XCTAssertTrue(form.contains("- \(o.rawValue)\n"), o.rawValue) }
        for id in ["scale", "result", "phone", "notes"] { XCTAssertTrue(form.contains("id: \(id)\n"), id) }
    }
}
