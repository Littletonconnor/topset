import SwiftUI

/// The one surface for content that belongs together: radius 24, the
/// surface fill, no border and no shadow. Cards never use glass: glass is
/// only for controls that float above content (the tab bar, the dock, back
/// buttons).
///
/// - `.plain` pads 16, for figures, a chart or a short block of text.
/// - `.hero` pads 20, for what to do next on a screen (Home's Today, the
///   program running). At most one per screen, always first, and its card
///   button is the screen's one blue action.
public struct Card<Content: View>: View {
    public enum Style: Sendable {
        case plain
        case hero
    }

    private let style: Style
    private let content: Content

    public init(_ style: Style = .plain, @ViewBuilder content: () -> Content) {
        self.style = style
        self.content = content()
    }

    public var body: some View {
        content
            .padding(style == .hero ? Space.s5 : Space.s4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardSurface()
    }
}

extension View {
    /// The card surface behind a view that lays out its own padding, such as
    /// a list of rows with hairlines between them or a chart that runs to
    /// the edge. Everything else uses `Card`.
    public func cardSurface() -> some View {
        background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        Card(.hero) {
            Text("Strength 5-Day").font(.topsetTitle1)
        }
        Card {
            Text("Push A").font(.topsetTitle2)
        }
    }
    .padding()
    .background(Palette.bg)
}
