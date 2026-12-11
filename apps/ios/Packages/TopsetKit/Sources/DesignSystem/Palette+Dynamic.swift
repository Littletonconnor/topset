import SwiftUI
import UIKit

extension Palette {
    /// A colour that resolves to `dark` or `light` from the trait collection.
    /// Tokens.swift, generated from packages/tokens, calls it for every colour.
    static func dynamic(dark: (hex: Int, alpha: Double), light: (hex: Int, alpha: Double)) -> Color {
        let darkColor = UIColor(hex: dark.hex, alpha: dark.alpha)
        let lightColor = UIColor(hex: light.hex, alpha: light.alpha)
        return Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? darkColor : lightColor })
    }
}

extension UIColor {
    /// `hex` is `0xRRGGBB`.
    convenience init(hex: Int, alpha: Double) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}
