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

    @Test("status colours are readable as words on bg and surface-1", arguments: styles)
    func statusText(style: UIUserInterfaceStyle) {
        for ink in [Palette.statusUp, Palette.attention, Palette.alert, Palette.record, Palette.paused] {
            #expect(contrast(ink, on: Palette.bg, style) >= 4.5)
            #expect(contrast(ink, on: Palette.surface1, style) >= 4.5)
        }
    }

    @Test("a name is readable on every plate", arguments: PlateColor.allCases)
    func plates(color: PlateColor) {
        #expect(contrast(color.ink, on: color.fill, .light) >= 4.5)
    }

    @Test("accent-text is readable on bg", arguments: styles)
    func accentText(style: UIUserInterfaceStyle) {
        #expect(contrast(Palette.accentText, on: Palette.bg, style) >= 4.5)
    }

    @Test("on-accent is readable on a blue fill", arguments: styles)
    func onAccent(style: UIUserInterfaceStyle) {
        #expect(contrast(Palette.onAccent, on: Palette.accent, style) >= 4.5)
    }

    @Test("a tinted button's label is readable on its wash over a card", arguments: styles)
    func tintedLabel(style: UIUserInterfaceStyle) {
        #expect(contrast(Palette.onAccentTint, on: Palette.accentTint, over: Palette.surface1, style) >= 4.5)
    }

    @Test("Increase Contrast makes the quiet text stronger, 7:1 or better", arguments: styles)
    func increasedContrast(style: UIUserInterfaceStyle) {
        #expect(contrast(Palette.ink2, on: Palette.bg, style, high: true) >= 7)
        #expect(contrast(Palette.accentText, on: Palette.bg, style, high: true) >= 7)
        #expect(contrast(Palette.onAccent, on: Palette.accent, style, high: true) >= 6.5)
        #expect(
            contrast(Palette.ink2, on: Palette.bg, style, high: true) > contrast(Palette.ink2, on: Palette.bg, style))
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

private func rgba(_ color: Color, _ style: UIUserInterfaceStyle, high: Bool = false) -> RGBA {
    let traits = UITraitCollection { traits in
        traits.userInterfaceStyle = style
        traits.accessibilityContrast = high ? .high : .normal
    }
    let resolved = UIColor(color).resolvedColor(with: traits)
    var red: CGFloat = 0
    var green: CGFloat = 0
    var blue: CGFloat = 0
    var alpha: CGFloat = 0
    resolved.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
    return RGBA(red: red, green: green, blue: blue, alpha: alpha)
}

/// WCAG 2 contrast ratio, compositing a translucent foreground over the background.
func contrast(_ foreground: Color, on background: Color, _ style: UIUserInterfaceStyle, high: Bool = false) -> Double {
    ratio(rgba(foreground, style, high: high), on: rgba(background, style, high: high))
}

/// The same for text on a translucent fill, itself over `card`.
private func contrast(_ foreground: Color, on fill: Color, over card: Color, _ style: UIUserInterfaceStyle) -> Double {
    ratio(rgba(foreground, style), on: blend(rgba(fill, style), over: rgba(card, style)))
}

private func ratio(_ foreground: RGBA, on background: RGBA) -> Double {
    let blended = blend(foreground, over: background)
    let lighter = max(luminance(blended), luminance(background))
    let darker = min(luminance(blended), luminance(background))
    return (lighter + 0.05) / (darker + 0.05)
}

private func blend(_ top: RGBA, over bottom: RGBA) -> RGBA {
    RGBA(
        red: top.red * top.alpha + bottom.red * (1 - top.alpha),
        green: top.green * top.alpha + bottom.green * (1 - top.alpha),
        blue: top.blue * top.alpha + bottom.blue * (1 - top.alpha),
        alpha: 1)
}

private func luminance(_ color: RGBA) -> Double {
    func channel(_ value: Double) -> Double {
        value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
    }
    return 0.2126 * channel(color.red) + 0.7152 * channel(color.green) + 0.0722 * channel(color.blue)
}
