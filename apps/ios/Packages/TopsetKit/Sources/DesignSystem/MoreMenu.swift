import SwiftUI
import UIKit

/// The one ⋯ button for the actions a screen, card or row keeps out of
/// sight: edit, add a note, swap, delete. Always the `ellipsis` symbol, never
/// a word, so it reads the same on every screen and matches iOS.
///
/// - `.toolbar`: in a navigation bar or sheet header, beside the close
///   button. The system draws it on glass, icon only.
/// - `.inline`: at the trailing end of a card or row title, a 32 pt circle on
///   the control fill that takes taps across 44 pt. Beside a title, put both
///   in an `HStack(alignment: .titleMiddle)` and mark the title with
///   `.titleMiddle(.title1)`: the circle's centre then sits on the middle of
///   the title's capitals, where the eye reads it, not on its line box.
/// - `.swipeAction`: behind a card swiped left, as on an iPhone
///   notification: a tall panel with the ⋯ in a circle and "Options" under it.
///
/// VoiceOver reads the label, "More" or "More for Bench Press".
public struct MoreMenu<Content: View>: View {
    public enum Placement {
        case toolbar
        case inline
        case swipeAction
    }

    /// The only place the app names the ⋯ symbol; SwiftLint's `more_menu`
    /// rule keeps it that way.
    private static var systemImage: String { "ellipsis" }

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
            // The system symbol, and no title at all: a bar button whose label
            // carries a title can show the word instead of the symbol.
            Menu(content: content) {
                Image(systemName: Self.systemImage)
            }
            .accessibilityLabel(label)
        case .inline:
            Menu(content: content) {
                Image(systemName: Self.systemImage)
                    .font(.callout.weight(.bold))
                    .foregroundStyle(Palette.ink2)
                    // The circle stays 32 pt, so its dots stop growing before they leave it.
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .frame(width: 32, height: 32)
                    .background(Palette.fillControl, in: .circle)
                    .frame(width: width, height: HitTarget.min)
                    .contentShape(.rect)
            }
            .accessibilityLabel(label)
        case .swipeAction:
            Menu(content: content) {
                VStack(spacing: Space.s1) {
                    Image(systemName: Self.systemImage)
                        .font(.body.weight(.semibold))
                        .frame(width: 36, height: 36).inFixedShape()
                        .background(Palette.fillControl, in: .circle)
                    Text("Options").font(.topsetFootnote.weight(.semibold))
                }
                .foregroundStyle(Palette.ink)
                .frame(width: width, alignment: .center)
                .frame(maxHeight: .infinity)
                .cardSurface()
                .contentShape(.rect)
            }
            .accessibilityLabel(label)
        }
    }
}

extension VerticalAlignment {
    /// The optical middle of a title's first line: half its cap height above
    /// its baseline. A view without its own guide lines up by its centre, so
    /// the inline ⋯ centres on it as is.
    public static let titleMiddle = VerticalAlignment(TitleMiddle.self)

    private enum TitleMiddle: AlignmentID {
        static func defaultValue(in dimensions: ViewDimensions) -> CGFloat {
            dimensions[VerticalAlignment.center]
        }
    }
}

extension View {
    /// Places `.titleMiddle` on the middle of this view's first line of
    /// capitals, for text in `style`, at the lifter's text size.
    public func titleMiddle(_ style: UIFont.TextStyle) -> some View {
        modifier(TitleMiddleGuide(style: style))
    }
}

private struct TitleMiddleGuide: ViewModifier {
    let style: UIFont.TextStyle
    @Environment(\.dynamicTypeSize) private var size

    func body(content: Content) -> some View {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(size))
        let capHeight = UIFont.preferredFont(forTextStyle: style, compatibleWith: traits).capHeight
        content.alignmentGuide(.titleMiddle) { $0[.firstTextBaseline] - capHeight / 2 }
    }
}
