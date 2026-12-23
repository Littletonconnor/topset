import SwiftUI

extension View {
    /// Keeps a screen's cards, rows and docks in one centred column on a wide
    /// display, such as an open iPhone Duo, so lines stay short enough to read
    /// and a button stays under a thumb. The spare width goes to the safe area
    /// on each side, as iPhone does in landscape: backgrounds still fill the
    /// display and a drag beside the column still scrolls. A phone narrower
    /// than the column is left as it is. Put it around a whole tab or cover.
    public func pageWidth() -> some View {
        modifier(PageWidth())
    }
}

/// The widest a page's column gets, and the space left each side of it.
enum PageColumn {
    static let widest: CGFloat = 600

    static func margin(in width: CGFloat) -> CGFloat {
        max(0, (width - widest) / 2)
    }
}

private struct PageWidth: ViewModifier {
    @State private var width: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .safeAreaPadding(.horizontal, PageColumn.margin(in: width))
            .onGeometryChange(for: CGFloat.self) {
                $0.size.width
            } action: {
                width = $0
            }
    }
}
