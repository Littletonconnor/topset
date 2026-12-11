import DesignSystem
import SwiftUI
import Testing
import UIKit

/// Text tokens must stay readable in both themes: WCAG 2 asks for 4.5:1 for
/// body text. These pairs are the ones the design system promises.
@Suite("Palette contrast")
struct PaletteTests {
    nonisolated static let styles: [UIUserInterfaceStyle] = [.dark, .light]

    @Test("ink-2 is readable on bg and surface-1", arguments: styles)
    func secondaryText(style: UIUserInterfaceStyle) {
        #expect(contrast(Palette.ink2, on: Palette.bg, style) >= 4.5)
        #expect(contrast(Palette.ink2, on: Palette.surface1, style) >= 4.5)
    }

    @Test("accent-text is readable on bg", arguments: styles)
    func accentText(style: UIUserInterfaceStyle) {
        #expect(contrast(Palette.accentText, on: Palette.bg, style) >= 4.5)
    }

    @Test("on-accent is readable on a volt fill", arguments: styles)
    func onAccent(style: UIUserInterfaceStyle) {
        #expect(contrast(Palette.onAccent, on: Palette.accent, style) >= 4.5)
    }

    @Test("bg is true black in dark mode")
    func trueBlack() {
        let black = rgba(Palette.bg, .dark)
        #expect(black.red == 0 && black.green == 0 && black.blue == 0)
    }
}

private struct RGBA {
    var red: Double
    var green: Double
    var blue: Double
    var alpha: Double
}

private func rgba(_ color: Color, _ style: UIUserInterfaceStyle) -> RGBA {
    let resolved = UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
    var red: CGFloat = 0
    var green: CGFloat = 0
    var blue: CGFloat = 0
    var alpha: CGFloat = 0
    resolved.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
    return RGBA(red: red, green: green, blue: blue, alpha: alpha)
}

/// WCAG 2 contrast ratio, compositing a translucent foreground over the background.
private func contrast(_ foreground: Color, on background: Color, _ style: UIUserInterfaceStyle) -> Double {
    let fg = rgba(foreground, style)
    let bg = rgba(background, style)
    let blended = RGBA(
        red: fg.red * fg.alpha + bg.red * (1 - fg.alpha),
        green: fg.green * fg.alpha + bg.green * (1 - fg.alpha),
        blue: fg.blue * fg.alpha + bg.blue * (1 - fg.alpha),
        alpha: 1
    )
    let lighter = max(luminance(blended), luminance(bg))
    let darker = min(luminance(blended), luminance(bg))
    return (lighter + 0.05) / (darker + 0.05)
}

private func luminance(_ color: RGBA) -> Double {
    func channel(_ value: Double) -> Double {
        value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
    }
    return 0.2126 * channel(color.red) + 0.7152 * channel(color.green) + 0.0722 * channel(color.blue)
}
