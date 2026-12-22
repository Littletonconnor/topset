import SwiftUI
import UIKit

extension Palette {
    /// `hex` is `0xRRGGBB`.
    typealias Value = (hex: Int, alpha: Double)

    /// A colour that resolves to `dark` or `light` from the trait collection,
    /// and to the `highContrast` pair while Increase Contrast is on.
    /// Tokens.swift, generated from packages/tokens, calls it for every colour.
    /// UIKit resolves the colour on whatever thread draws it (SwiftUI renders
    /// timer text off the main thread), so the provider must not be tied to
    /// the main actor: a main-actor closure traps there.
    nonisolated static func dynamic(dark: Value, light: Value, highContrast: (dark: Value, light: Value)? = nil)
        -> Color
    {
        let usual = (dark: UIColor(dark), light: UIColor(light))
        let high = highContrast.map { (dark: UIColor($0.dark), light: UIColor($0.light)) } ?? usual
        return Color(
            uiColor: UIColor { @Sendable traits in
                let pair = traits.accessibilityContrast == .high ? high : usual
                return traits.userInterfaceStyle == .dark ? pair.dark : pair.light
            })
    }
}

extension UIColor {
    /// `hex` is `0xRRGGBB`.
    nonisolated convenience init(_ value: Palette.Value) {
        self.init(hex: value.hex, alpha: value.alpha)
    }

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
