import DesignSystem
import SwiftUI

/// Where a sky is on the screen.
struct SkyPlace: Equatable {
    /// The status and navigation bars' height.
    let top: CGFloat
    /// The spare width each side of the page on a wide display, which the sky fills.
    let margin: CGFloat
    let width: CGFloat

    /// The ground that runs on under the page's rounded top.
    static let tuck: CGFloat = Radius.xl
}

/// The page of a lift or a kind of cardio: a sky from the very top of the
/// screen, then the rest on a page that slides up over its ground.
struct SkyPage<Sky: View, Rest: View>: View {
    /// "Barbell Bench Press", which the bar says once the sky's own has gone up under it.
    let title: String
    let light: TrailLight
    @ViewBuilder let sky: (SkyPlace) -> Sky
    @ViewBuilder let rest: Rest

    /// The name has gone up under the bar, which takes over saying it.
    @State private var isScrolled = false
    private static var nameHeight: CGFloat { 40 }

    var body: some View {
        GeometryReader { proxy in
            let bars = proxy.safeAreaInsets
            ScrollView {
                VStack(spacing: 0) {
                    sky(SkyPlace(top: bars.top, margin: bars.leading, width: proxy.size.width))
                    page.padding(.top, -SkyPlace.tuck)
                }
            }
            .titleOnScroll(title, after: Self.nameHeight)
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top > Self.nameHeight
            } action: { _, scrolled in
                isScrolled = scrolled
            }
            .clearStatusBar(on: light)
            .overlay(alignment: .top) { bar(height: bars.top).padding(.horizontal, -bars.leading) }
            // The sky runs up behind the bar, so the system's own edge would sit over it from the start.
            .scrollEdgeEffectHidden(true, for: .top)
            .ignoresSafeArea(edges: .top)
        }
        .background(Palette.bg)
    }

    private var page: some View {
        VStack(alignment: .leading, spacing: Space.s4) { rest }
            // Full width from the first frame, before the history is read.
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s4)
            .padding(.bottom, Space.s6)
            .background(
                Palette.bg, in: UnevenRoundedRectangle(topLeadingRadius: Radius.xl, topTrailingRadius: Radius.xl))
    }

    /// Behind the name and the buttons once the page scrolls under them.
    private func bar(height: CGFloat) -> some View {
        Rectangle().fill(.bar)
            .overlay(alignment: .bottom) { Divider().overlay(Palette.separator) }
            .frame(height: height)
            .opacity(isScrolled ? 1 : 0)
            .motion(.fade, value: isScrolled)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
