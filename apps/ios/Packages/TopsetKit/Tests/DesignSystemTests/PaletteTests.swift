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
        #expect(black.r == 0 && black.g == 0 && black.b == 0)
    }
}

private struct RGBA {
    var r: Double, g: Double, b: Double, a: Double
}

private func rgba(_ color: Color, _ style: UIUserInterfaceStyle) -> RGBA {
    let resolved = UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
    var r: CGFloat = 0
    var g: CGFloat = 0
    var b: CGFloat = 0
    var a: CGFloat = 0
    resolved.getRed(&r, green: &g, blue: &b, alpha: &a)
    return RGBA(r: r, g: g, b: b, a: a)
}

/// WCAG 2 contrast ratio, compositing a translucent foreground over the background.
private func contrast(_ foreground: Color, on background: Color, _ style: UIUserInterfaceStyle) -> Double {
    let fg = rgba(foreground, style)
    let bg = rgba(background, style)
    let blended = RGBA(
        r: fg.r * fg.a + bg.r * (1 - fg.a),
        g: fg.g * fg.a + bg.g * (1 - fg.a),
        b: fg.b * fg.a + bg.b * (1 - fg.a),
        a: 1
    )
    let lighter = max(luminance(blended), luminance(bg))
    let darker = min(luminance(blended), luminance(bg))
    return (lighter + 0.05) / (darker + 0.05)
}

private func luminance(_ c: RGBA) -> Double {
    func channel(_ v: Double) -> Double {
        v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
    }
    return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b)
}
