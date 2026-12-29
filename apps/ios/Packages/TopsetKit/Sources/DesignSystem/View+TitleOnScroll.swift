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
    ///
    /// The bar is solid once the page is under it: with the system's soft edge, words
    /// showed through the title on one page after another.
    public func titleOnScroll(_ title: String, after: CGFloat = 56) -> some View {
        modifier(TitleOnScroll(title: title, after: after))
    }

    /// The same bar for a page that knows itself when its header has gone, such as one of several side by side.
    public func barTitle(_ title: String, isShown: Bool) -> some View {
        modifier(BarTitle(title: title, isShown: isShown))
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
            .scrollEdgeEffectStyle(.hard, for: .top)
            .barTitle(title, isShown: shown)
    }
}

private struct BarTitle: ViewModifier {
    let title: String
    let isShown: Bool

    func body(content: Content) -> some View {
        content
            .navigationTitle(Text(verbatim: title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(verbatim: title)
                        .font(.topsetHeadline)
                        .foregroundStyle(Palette.ink)
                        .lineLimit(1).inFixedShape()
                        .opacity(isShown ? 1 : 0)
                        .motion(.fade, value: isShown)
                        .accessibilityHidden(!isShown)
                }
            }
    }
}
