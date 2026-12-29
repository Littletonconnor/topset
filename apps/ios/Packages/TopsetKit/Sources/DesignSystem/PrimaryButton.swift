import SwiftUI

/// The one blue action on a screen (Start workout, Log set, Accept): a solid
/// blue capsule, full width, `HitTarget.button` tall (`HitTarget.primary` in
/// the live workout), so it reads at full
/// strength over anything scrolling behind it. (A blue-tinted glass button
/// washes out over content.) Use it once per screen, in the bottom third.
public struct PrimaryButton: View {
    private let title: Text
    private let systemImage: String?
    private let detail: String?
    private let action: () -> Void
    private var isWorking = false
    private var leading: AnyView?
    private var shortTitle: LocalizedStringKey?
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.gymSized) private var gymSized

    public init(_ title: LocalizedStringKey, systemImage: String? = nil, action: @escaping () -> Void) {
        self.title = Text(title)
        self.systemImage = systemImage
        self.detail = nil
        self.action = action
    }

    /// A title with a figure after it, as on the dock: "Log set 2 · 185 × 8".
    public init(_ title: String, systemImage: String? = nil, detail: String?, action: @escaping () -> Void) {
        self.title = Text(verbatim: title)
        self.systemImage = systemImage
        self.detail = detail
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s2) {
                if isWorking {
                    StackLoader(tint: Palette.onAccent)
                } else if let leading {
                    leading
                } else if let systemImage {
                    Image(systemName: systemImage).fontWeight(.bold)
                }
                label
                if let detail {
                    Text(verbatim: "·")
                    Text(verbatim: detail).monospacedDigit()
                }
            }
            .font(.topsetHeadline)
            .foregroundStyle(isEnabled ? Palette.onAccent : Palette.ink2)
            // Wraps at the largest text sizes rather than cutting the label short.
            .maxLines(2)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, Space.s3)
            .frame(maxWidth: .infinity, minHeight: gymSized ? HitTarget.primary : HitTarget.button)
        }
        .buttonStyle(SolidAccentStyle())
        .allowsHitTesting(!isWorking)
    }

    @ViewBuilder private var label: some View {
        if let shortTitle, typeSize.isAccessibilitySize {
            Text(shortTitle).accessibilityLabel(title)
        } else {
            title
        }
    }

    /// Puts a small view in place of the icon, such as an AI app's tile on
    /// "Ask ChatGPT".
    public func leading(_ view: some View) -> PrimaryButton {
        var copy = self
        copy.leading = AnyView(view)
        return copy
    }

    /// Fewer words for the accessibility text sizes, where the page already names the workout and a button of four
    /// lines would cover it. VoiceOver and Voice Control keep all of them.
    public func short(_ title: LocalizedStringKey?) -> PrimaryButton {
        var copy = self
        copy.shortTitle = title
        return copy
    }

    /// Shows the Stack loader in place of the icon and ignores taps, for the
    /// rare action that waits on the network (signing in).
    public func working(_ isWorking: Bool) -> PrimaryButton {
        var copy = self
        copy.isWorking = isWorking
        return copy
    }
}

/// The primary button for an action that hands something to another app or
/// device, such as Send to my computer: the share sheet, in the same solid
/// blue as `PrimaryButton`.
public struct PrimaryShareLink: View {
    private let title: LocalizedStringKey
    private let item: String

    public init(_ title: LocalizedStringKey, item: String) {
        self.title = title
        self.item = item
    }

    public var body: some View {
        ShareLink(item: item) { ShareLabel(title: title) }.buttonStyle(SolidAccentStyle())
    }
}

/// The system share sheet for a picture, drawn when the sheet asks for it. Only
/// the picture goes. The preview has no title because Messages puts a title in
/// the message as text; the picture stands for itself at the top of the sheet.
public struct PictureShareLink<Picture: Transferable, Label: View>: View {
    private let picture: Picture
    private let label: Label

    public init(picture: Picture, @ViewBuilder label: () -> Label) {
        self.picture = picture
        self.label = label()
    }

    public var body: some View {
        ShareLink(item: picture, preview: SharePreview(Text(verbatim: ""), image: picture)) { label }
    }
}

/// The one blue action on a sheet when it is the share sheet for a picture.
public struct PrimaryPictureLink<Picture: Transferable>: View {
    private let title: LocalizedStringKey
    private let picture: Picture

    public init(_ title: LocalizedStringKey, picture: Picture) {
        self.title = title
        self.picture = picture
    }

    public var body: some View {
        PictureShareLink(picture: picture) { ShareLabel(title: title) }.buttonStyle(SolidAccentStyle())
    }
}

private struct ShareLabel: View {
    @Environment(\.gymSized) private var gymSized
    let title: LocalizedStringKey

    var body: some View {
        Text(title)
            .font(.topsetHeadline)
            .foregroundStyle(Palette.onAccent)
            .maxLines(2)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, Space.s3)
            .frame(maxWidth: .infinity, minHeight: gymSized ? HitTarget.primary : HitTarget.button)
    }
}

/// Solid blue with a soft shadow that lifts it off content behind it; it
/// dims and shrinks a little while pressed, as system buttons do. Disabled,
/// it turns to the card surface with secondary text, which still reads at
/// 4.5:1 where faded blue and white did not.
private struct SolidAccentStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(isEnabled ? Palette.accent : Palette.surface1, in: .capsule)
            .shadow(color: .black.opacity(isEnabled ? 0.18 : 0), radius: 12, y: 4)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .motion(.tap, value: configuration.isPressed)
            .contentShape(.capsule)
    }
}

/// A plain action beside the primary one, such as "Add a note": a solid
/// control fill, never blue.
public struct SecondaryButton: View {
    @Environment(\.gymSized) private var gymSized
    private let title: LocalizedStringKey
    private let systemImage: String?
    private let action: () -> Void

    public init(_ title: LocalizedStringKey, systemImage: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s2) {
                if let systemImage { Image(systemName: systemImage) }
                Text(title)
            }
            .font(.topsetHeadline)
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, Space.s4)
            .frame(maxWidth: .infinity, minHeight: gymSized ? HitTarget.gym : HitTarget.button)
            .background(Palette.fillControl, in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    VStack {
        Spacer()
        SecondaryButton("Add exercise", systemImage: "plus") {}
        PrimaryButton("Log set 2", systemImage: "checkmark", detail: "185 × 8") {}
        PrimaryButton("Start workout") {}
        PrimaryButton("Send code") {}.working(true)
    }
    .padding(Space.s4)
    .background(Palette.bg)
}
