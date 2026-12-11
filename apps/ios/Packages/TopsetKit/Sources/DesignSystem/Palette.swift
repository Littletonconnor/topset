import SwiftUI
import UIKit

/// The colour tokens from the design system, direction A "Instrument".
///
/// Each colour carries a dark and a light value and resolves itself from the
/// trait collection, so views never branch on the colour scheme. Dark is the
/// primary theme: true black keeps OLED screens dim between sets.
///
/// Hand-written until `packages/tokens` generates this file; keep names and
/// values identical to `tokens.json` so the generated version is a drop-in.
public enum Palette {
    /// Screen background.
    public static let bg = dynamic(dark: 0x000000, light: 0xF2F2F7)
    /// Cards, grouped lists and stat tiles on `bg`.
    public static let surface1 = dynamic(dark: 0x141414, light: 0xFFFFFF)
    /// The current set row and sheets.
    public static let surface2 = dynamic(dark: 0x1C1C1E, light: 0xE9E9EE)
    /// Avatars and solid chips on `surface1`.
    public static let surface3 = dynamic(dark: 0x2C2C2E, light: 0xD8D8DE)

    /// Secondary buttons, steppers, RPE pills and icon buttons.
    public static let fillControl = dynamic(dark: (0xFFFFFF, 0.10), light: (0x000000, 0.06))
    /// Pressed controls and the current set's check button.
    public static let fillControlStrong = dynamic(dark: (0xFFFFFF, 0.14), light: (0x000000, 0.10))

    /// Primary text and numbers.
    public static let ink = dynamic(dark: 0xFFFFFF, light: 0x000000)
    /// Secondary text. Passes 4.5:1 on `bg` and `surface1` in both themes.
    public static let ink2 = dynamic(dark: (0xEBEBF5, 0.62), light: (0x3C3C43, 0.78))
    /// Icons of upcoming items and chevrons. Never text.
    public static let ink3 = dynamic(dark: (0xEBEBF5, 0.45), light: (0x3C3C43, 0.50))

    /// Volt. A fill, never text: always pair it with `onAccent`.
    public static let accent = dynamic(dark: 0xC8FF3D, light: 0xC8FF3D)
    /// Ink on an `accent` fill.
    public static let onAccent = dynamic(dark: 0x0A0A0A, light: 0x0A0A0A)
    /// Accent as text or a line; darkens to olive in light mode for 4.5:1.
    public static let accentText = dynamic(dark: 0xC8FF3D, light: 0x3F5C00)

    /// Inset outline on the current set row.
    public static let accentRing = dynamic(dark: (0xC8FF3D, 0.35), light: (0x3F5C00, 0.35))

    /// Readiness and status only, always next to a word.
    public static let ready = dynamic(dark: 0x34C759, light: 0x248A3D)
    public static let caution = dynamic(dark: 0xFFD60A, light: 0xA05A00)
    public static let alert = dynamic(dark: 0xFF453A, light: 0xD70015)

    /// Hairlines between list rows.
    public static let separator = dynamic(dark: (0xFFFFFF, 0.08), light: (0x3C3C43, 0.16))
}

extension Palette {
    private static func dynamic(dark: Int, light: Int) -> Color {
        dynamic(dark: (dark, 1), light: (light, 1))
    }

    private static func dynamic(dark: (hex: Int, alpha: Double), light: (hex: Int, alpha: Double)) -> Color {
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
