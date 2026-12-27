// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Indirizzo che apre una segnalazione GitHub già compilata: i nomi dei campi sono gli `id` dei moduli
/// in `.github/ISSUE_TEMPLATE`. L'app non invia nulla da sola.
public enum ReportLink {
    /// I valori sono le voci esatte del modulo.
    public enum Outcome: String, CaseIterable, Sendable {
        case works = "Funziona tutto / Everything works"
        case weightOnly = "Solo il peso / Weight only"
        case wrongValues = "Valori sbagliati / Wrong values"
        case notDetected = "Non viene rilevata / Not detected"
    }

    /// Oltre circa 8000 caratteri GitHub rifiuta l'indirizzo.
    static let maxLength = 7000
    private static let base = "https://github.com/Konron84/pesata-ios/issues/new"

    public static func test(scale: String, outcome: Outcome, device: String, notes: String) -> URL? {
        let result = outcome.rawValue.components(separatedBy: " / ").last ?? ""
        return url(text: notes) { notes in
            [("template", "bilancia.yml"), ("title", "[Test] \(scale): \(result)"), ("scale", scale),
             ("result", outcome.rawValue), ("phone", device), ("notes", notes)]
        }
    }

    public static func suggestion(_ idea: String, device: String) -> URL? {
        url(text: idea) { [("template", "suggerimento.yml"), ("title", "[Idea] "), ("idea", "\($0)\n\n\(device)")] }
    }

    /// Accorcia il testo libero finché l'indirizzo rientra nel limite.
    private static func url(text: String, fields: (String) -> [(String, String)]) -> URL? {
        var text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        while true {
            let query = fields(text).map { "\($0)=\(encode($1))" }.joined(separator: "&")
            if base.count + query.count < maxLength || text.isEmpty { return URL(string: "\(base)?\(query)") }
            text = String(text.dropLast(max(1, text.count / 10)))
        }
    }

    private static func encode(_ s: String) -> String {
        let plain = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
        return s.addingPercentEncoding(withAllowedCharacters: plain) ?? ""
    }
}
