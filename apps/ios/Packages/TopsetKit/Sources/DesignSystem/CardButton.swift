import SwiftUI

/// The full-width 50 pt capsule for the action a card or sheet exists for:
/// Start Squat day on the hero card, Build it yourself and Ask Claude on an
/// empty card. A button's size says where it lives: the dock gets
/// `PrimaryButton` (64) and `SecondaryButton` (56), a card or sheet gets
/// this, a row gets a pill (36).
///
/// - `.filled`: the screen's one blue action.
/// - `.tinted`: a quieter action on an opaque card (See the weeks). Its fill is
///   see-through, so it never floats over what scrolls, and a Start is always solid.
/// - `.gray`: the alternative.
///
/// Two short labels may sit side by side in an `HStack`. Leave out an icon
/// that repeats the label; an AI app's mark is the one exception. At the
/// accessibility text sizes the icon goes, so the label has the whole width.
public struct CardButton: View {
    public enum Weight: Sendable {
        case filled
        case tinted
        case gray
    }

    /// Taller than a pill, shorter than the dock's buttons.
    public static let height: CGFloat = 50

    private let title: Text
    private let weight: Weight
    private let systemImage: String?
    private let action: () -> Void
    private var leading: AnyView?
    private var shortTitle: LocalizedStringKey?
    @Environment(\.dynamicTypeSize) private var typeSize

    public init(
        _ title: LocalizedStringKey, _ weight: Weight = .filled, systemImage: String? = nil,
        action: @escaping () -> Void
    ) {
        self.title = Text(title)
        self.weight = weight
        self.systemImage = systemImage
        self.action = action
    }

    /// A label made at run time, such as "Start \(day.name)".
    public init(
        verbatim title: String, _ weight: Weight = .filled, systemImage: String? = nil, action: @escaping () -> Void
    ) {
        self.title = Text(verbatim: title)
        self.weight = weight
        self.systemImage = systemImage
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s2) {
                if let leading {
                    leading
                } else if let systemImage, !typeSize.isAccessibilitySize {
                    Image(systemName: systemImage).fontWeight(.semibold).accessibilityHidden(true)
                }
                label
            }
            .font(.topsetHeadline)
            // Wraps at the largest text sizes rather than cutting the label short.
            .maxLines(2)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, Space.s4)
            .frame(maxWidth: .infinity, minHeight: Self.height)
        }
        .buttonStyle(CardButtonStyle(weight: weight))
    }

    @ViewBuilder private var label: some View {
        if let shortTitle, typeSize.isAccessibilitySize {
            Text(shortTitle).accessibilityLabel(title)
        } else {
            title
        }
    }

    /// Fewer words for the accessibility text sizes, where the page already names the workout and a button of four
    /// lines would cover it. VoiceOver and Voice Control keep all of them.
    public func short(_ title: LocalizedStringKey?) -> CardButton {
        var copy = self
        copy.shortTitle = title
        return copy
    }

    /// Puts a small view in place of the icon, such as the AI's mark on
    /// "Ask Claude".
    public func leading(_ view: some View) -> CardButton {
        var copy = self
        copy.leading = AnyView(view)
        return copy
    }
}

/// Filled, tinted or gray on a capsule; dims and shrinks a little while
/// pressed, as system buttons do.
struct CardButtonStyle: ButtonStyle {
    let weight: CardButton.Weight
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(ink)
            .background(fill, in: .capsule)
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.45)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .motion(.tap, value: configuration.isPressed)
            .contentShape(.capsule)
    }

    private var ink: Color {
        switch weight {
        case .filled: Palette.onAccent
        case .tinted: Palette.onAccentTint
        case .gray: Palette.ink
        }
    }

    private var fill: Color {
        switch weight {
        case .filled: Palette.accent
        case .tinted: Palette.accentTint
        case .gray: Palette.fillControl
        }
    }
}

#Preview {
    VStack(spacing: Space.s3) {
        CardButton("Start Squat day", systemImage: "play.fill") {}
        CardButton("Start Upper now", systemImage: "play.fill") {}
        CardButton("See the weeks", .tinted) {}
        CardButton("Ask Claude", .gray) {}.leading(AIMark(client: "claude", size: 24))
        HStack(spacing: Space.s3) {
            CardButton("Accept") {}
            CardButton("Edit first", .gray) {}
        }
    }
    .padding()
    .background(Palette.surface1)
}
