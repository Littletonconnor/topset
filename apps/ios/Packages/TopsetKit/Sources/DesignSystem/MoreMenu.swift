import SwiftUI

/// The one ⋯ button for the actions a screen, card or row keeps out of
/// sight: edit, add a note, swap, delete. Always the `ellipsis` glyph, never
/// a word, so it reads the same on every screen and matches iOS.
///
/// - `.toolbar`: in a navigation bar or sheet header, beside the close
///   button. The system draws it on glass, icon only.
/// - `.inline`: at the trailing end of a card or row title, a 32 pt circle on
///   the control fill that takes taps across 44 pt.
///
/// VoiceOver reads the label, "More" or "More for Bench Press".
public struct MoreMenu<Content: View>: View {
    public enum Placement {
        case toolbar
        case inline
    }

    /// The only place the app names the ⋯ glyph; SwiftLint's `more_menu`
    /// rule keeps it that way.
    private static var glyph: String { "ellipsis" }

    private let label: Text
    private let placement: Placement
    private let width: CGFloat
    private let content: () -> Content

    /// `width` sets the inline tap area's width, to line up with a column.
    public init(
        _ label: LocalizedStringKey = "More",
        placement: Placement = .toolbar,
        width: CGFloat = HitTarget.min,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.label = Text(label)
        self.placement = placement
        self.width = width
        self.content = content
    }

    public var body: some View {
        switch placement {
        case .toolbar:
            Menu(content: content) {
                Label {
                    label
                } icon: {
                    Image(glyph: Self.glyph)
                }
                .labelStyle(.iconOnly)
            }
        case .inline:
            Menu(content: content) {
                Image(glyph: Self.glyph)
                    .font(.callout.weight(.bold))
                    .foregroundStyle(Palette.ink2)
                    .frame(width: 32, height: 32)
                    .background(Palette.fillControl, in: .circle)
                    .frame(width: width, height: HitTarget.min)
                    .contentShape(.rect)
            }
            .accessibilityLabel(label)
        }
    }
}
