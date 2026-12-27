// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

extension Color {
    /// Per testi, simboli e grafico: contrasto di almeno 4,5:1 su pagina e schede, di più con Aumenta contrasto.
    static let brand = Color(uiColor: UIColor {
        switch ($0.userInterfaceStyle == .dark, $0.accessibilityContrast == .high) {
        case (false, false): UIColor(hex: 0x1F66BF)
        case (false, true): UIColor(hex: 0x0F4A94)
        case (true, false): UIColor(hex: 0x4A96F0)
        case (true, true): UIColor(hex: 0x8ABDFA)
        }
    })
    /// Sfondo dei pulsanti pieni, che hanno il testo bianco anche in modalità scura.
    static let brandFill = Color(uiColor: UIColor { UIColor(hex: $0.accessibilityContrast == .high ? 0x0F4A94 : 0x1F66BF) })
    static let page = Color(uiColor: .systemGroupedBackground)
    static let card = Color(uiColor: .secondarySystemGroupedBackground)
}

private extension UIColor {
    convenience init(hex: Int) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255, alpha: 1)
    }
}

extension Double {
    func text(_ digits: Int = 1) -> String { formatted(.number.precision(.fractionLength(digits))) }
    func signed(_ digits: Int = 1) -> String {
        formatted(.number.precision(.fractionLength(digits)).sign(strategy: .always(includingZero: false)))
    }
}

/// Affiancati se c'è posto, uno sotto l'altro con i caratteri molto grandi.
struct AdaptiveStack<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var size
    var spacing: CGFloat = 12
    @ViewBuilder let content: Content

    var body: some View {
        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: spacing))
                                              : AnyLayout(HStackLayout(spacing: spacing))
        layout { content }
    }
}

extension View {
    /// Pulsante in fondo allo schermo: da iOS 26 lo sfondo lo gestisce il sistema.
    @ViewBuilder func bottomBar(@ViewBuilder _ bar: () -> some View) -> some View {
        if #available(iOS 26, *) {
            safeAreaBar(edge: .bottom, content: bar)
        } else {
            safeAreaInset(edge: .bottom) { bar().background(.bar) }
        }
    }

    func cardStyle() -> some View {
        padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.card, in: .rect(cornerRadius: 20))
    }
}
