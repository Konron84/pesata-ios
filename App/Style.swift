// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

extension Color {
    /// #2A78D6 chiaro, #3987E5 scuro.
    static let brand = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
        ? UIColor(red: 0.224, green: 0.529, blue: 0.898, alpha: 1)
        : UIColor(red: 0.165, green: 0.471, blue: 0.839, alpha: 1) })
    static let page = Color(uiColor: .systemGroupedBackground)
    static let card = Color(uiColor: .secondarySystemGroupedBackground)
}

extension Double {
    func text(_ digits: Int = 1) -> String { formatted(.number.precision(.fractionLength(digits))) }
    func signed(_ digits: Int = 1) -> String {
        formatted(.number.precision(.fractionLength(digits)).sign(strategy: .always(includingZero: false)))
    }
}

extension View {
    func cardStyle() -> some View {
        padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.card, in: .rect(cornerRadius: 20))
    }
}
