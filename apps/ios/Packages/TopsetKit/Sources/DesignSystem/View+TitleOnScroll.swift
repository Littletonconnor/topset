import SwiftUI

extension View {
    /// The page's name in the navigation bar once the page's own header has
    /// scrolled away, as Music's album pages and the App Store do: the bar
    /// stays empty while the header shows the name, so it is never said twice,
    /// and the name is never lost on a long page. It also names the page for
    /// the Back button and its long-press menu on the screens it opens.
    ///
    /// Put it on the page's `ScrollView` or `List`. `after` is how far the
    /// page scrolls before the name shows: about the header's height.
    public func titleOnScroll(_ title: String, after: CGFloat = 56) -> some View {
        modifier(TitleOnScroll(title: title, after: after))
    }
}

private struct TitleOnScroll: ViewModifier {
    let title: String
    let after: CGFloat
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top > after
            } action: { _, scrolled in
                shown = scrolled
            }
            .navigationTitle(Text(verbatim: title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(verbatim: title)
                        .font(.topsetHeadline)
                        .foregroundStyle(Palette.ink)
                        .lineLimit(1)
                        .opacity(shown ? 1 : 0)
                        .motion(.fade, value: shown)
                        .accessibilityHidden(!shown)
                }
            }
    }
}
