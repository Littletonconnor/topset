import SwiftUI

/// Text styles from the design system, mapped onto Dynamic Type so they scale
/// with the reader's text size setting.
extension Font {
    /// Tab root titles come from `.navigationTitle` with the large display
    /// mode, so there is no `largeTitle` token here.
    public static let topsetTitle1 = Font.system(.title, weight: .heavy)
    public static let topsetTitle2 = Font.system(.title2, weight: .heavy)
    public static let topsetHeadline = Font.system(.headline, weight: .bold)
    public static let topsetBody = Font.system(.body)
    public static let topsetCallout = Font.system(.callout, weight: .medium)
    public static let topsetFootnote = Font.system(.footnote)
    /// Short uppercase labels such as SET, LB, REST. Pair with
    /// `.textCase(.uppercase)` and `.tracking(0.96)` (0.08 em at 12 pt).
    public static let topsetLabel = Font.system(.caption, weight: .bold)
    /// The "topset" wordmark beside the Stack mark. A fixed size: it is a
    /// logo, not text that reflows. Pair with `.tracking(-1.2)`.
    public static let topsetWordmark = Font.system(size: 24, weight: .heavy)
}

/// Numbers are the identity: heavy, tightly tracked and tabular, so weights and
/// timers do not jitter as digits change.
public enum NumberStyle {
    /// Live Activity rest countdown.
    case hero
    /// The value inside the stepper sheet.
    case xl
    /// The rest timer in the action dock.
    case lg
    /// Weight and reps in set rows.
    case md
    /// Stat tiles, RPE pills, readiness metrics.
    case sm

    var size: CGFloat {
        switch self {
        case .hero: 56
        case .xl: 48
        case .lg: 36
        case .md: 28
        case .sm: 20
        }
    }

    var weight: Font.Weight {
        switch self {
        case .hero, .xl, .lg: .heavy
        case .md, .sm: .bold
        }
    }
}

extension View {
    /// Sets a number in one of the five number styles. Sizes scale with
    /// Dynamic Type relative to `.title`.
    public func numberStyle(_ style: NumberStyle) -> some View {
        modifier(NumberStyleModifier(style: style))
    }
}

private struct NumberStyleModifier: ViewModifier {
    let style: NumberStyle
    @ScaledMetric(relativeTo: .title) private var scale: CGFloat = 1

    func body(content: Content) -> some View {
        content
            .font(.system(size: style.size * scale, weight: style.weight))
            .monospacedDigit()
            .tracking(-0.02 * style.size)
    }
}
