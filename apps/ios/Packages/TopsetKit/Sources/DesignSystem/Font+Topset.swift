import SwiftUI

/// Text styles from the design system, mapped onto Dynamic Type so they scale
/// with the reader's text size setting.
extension Font {
    /// Tab root titles come from `.navigationTitle` with the large display
    /// mode; this is the same system bold large title for a screen without a
    /// navigation bar, such as the workout summary. Titles stay bold, never
    /// heavy: heavy belongs to the one number a screen is about.
    public static let topsetLargeTitle = Font.system(.largeTitle, weight: .bold)
    public static let topsetTitle1 = Font.system(.title, weight: .bold)
    public static let topsetTitle2 = Font.system(.title2, weight: .bold)
    /// A row title that leads its group, such as the name on the profile row.
    public static let topsetTitle3 = Font.system(.title3, weight: .semibold)
    public static let topsetHeadline = Font.system(.headline)
    public static let topsetBody = Font.system(.body)
    public static let topsetCallout = Font.system(.callout, weight: .medium)
    public static let topsetFootnote = Font.system(.footnote)
    /// Short labels such as Set, Rest, Next, in sentence case like every
    /// other word in the app, never all capitals.
    public static let topsetLabel = Font.system(.caption, weight: .semibold)
    /// The smallest label, such as the phase under a week number. Scales with Dynamic Type.
    public static let topsetMicro = Font.system(.caption2, weight: .semibold)
    /// The "topset" wordmark beside the Stack mark. A fixed size: it is a
    /// logo, not text that reflows. Pair with `.tracking(-1.2)`.
    public static let topsetWordmark = Font.system(size: 24, weight: .heavy)
    /// An SF Symbol in a list row (``RowIcon``, log links). Fixed: the row keeps its rhythm.
    public static let topsetSymbolRow = Font.system(size: 19)
    /// An SF Symbol that leads a card, such as the first-program choices.
    public static let topsetSymbolCard = Font.system(size: 24)
    /// The SF Symbol above an empty state's title.
    public static let topsetSymbolEmpty = Font.system(size: 40)
    /// A digit on the set keypad, as on Apple's number pad. Fixed, like the
    /// Phone app's keys: the pad keeps the keyboard's height.
    public static let topsetKey = Font.system(size: 26)
    /// The letters under a keypad digit (ABC, DEF).
    public static let topsetKeyLetters = Font.system(size: 11, weight: .semibold)
    /// The five big RPE keys, 6 to 10.
    public static let topsetRPEKey = Font.system(size: 36)
    /// Words on a shared picture. Fixed: the picture is one size for everyone who sees it, whatever
    /// the lifter's own text size.
    public static func topsetPicture(_ size: CGFloat, _ weight: Font.Weight = .medium) -> Font {
        Font.system(size: size, weight: weight)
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

extension View {
    /// The countdown in the big rest timer's ring, read from the floor between
    /// sets. Fixed, like the ring it fills: it is far past the largest text already.
    public func restCountdown() -> some View {
        font(.system(size: 72, weight: .bold)).monospacedDigit().tracking(-1.5)
    }
}

extension View {
    /// A live run's figure, rounded like Apple's Workout app so it reads at a
    /// glance mid-stride. The lead line (distance, or time on a treadmill) is
    /// the one big number; the others share one smaller size. Scales with
    /// Dynamic Type relative to `.title`.
    public func runFigure(lead: Bool) -> some View {
        modifier(RunFigureModifier(lead: lead))
    }
}

private struct RunFigureModifier: ViewModifier {
    let lead: Bool
    @ScaledMetric(relativeTo: .title) private var scale: CGFloat = 1

    func body(content: Content) -> some View {
        content
            .font(.system(size: (lead ? 88 : 52) * scale, weight: lead ? .bold : .semibold, design: .rounded))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }
}
