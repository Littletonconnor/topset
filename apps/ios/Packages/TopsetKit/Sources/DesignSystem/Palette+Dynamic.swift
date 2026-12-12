import SwiftUI
import UIKit

extension Palette {
    /// A colour that resolves to `dark` or `light` from the trait collection.
    /// Tokens.swift, generated from packages/tokens, calls it for every colour.
    /// UIKit resolves the colour on whatever thread draws it (SwiftUI renders
    /// timer text off the main thread), so the provider must not be tied to
    /// the main actor: a main-actor closure traps there.
    nonisolated static func dynamic(dark: (hex: Int, alpha: Double), light: (hex: Int, alpha: Double)) -> Color {
        let darkColor = UIColor(hex: dark.hex, alpha: dark.alpha)
        let lightColor = UIColor(hex: light.hex, alpha: light.alpha)
        return Color(
            uiColor: UIColor { @Sendable traits in traits.userInterfaceStyle == .dark ? darkColor : lightColor })
    }
}

extension UIColor {
    /// `hex` is `0xRRGGBB`.
    nonisolated convenience init(hex: Int, alpha: Double) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}
