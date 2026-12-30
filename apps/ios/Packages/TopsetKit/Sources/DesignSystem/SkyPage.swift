import SwiftUI

/// Where a sky is on the screen.
public struct SkyPlace: Equatable, Sendable {
    /// The status and navigation bars' height.
    public let top: CGFloat
    /// The spare width each side of the page on a wide display, which the sky fills.
    public let margin: CGFloat
    public let width: CGFloat

    /// The ground that runs on under the page's rounded top.
    public static let tuck: CGFloat = Radius.xl
    /// More room over the page's first words when it opens on a section's title rather than a card.
    public static let overTitle: CGFloat = Space.s3
    /// How far a page scrolls before its bar says its name.
    static let nameHeight: CGFloat = 40

    public init(top: CGFloat, margin: CGFloat, width: CGFloat) {
        self.top = top
        self.margin = margin
        self.width = width
    }
}

/// A page that opens on a sky: the picture from the very top of the screen,
/// then the rest on a page that slides up over its ground.
public struct SkyPage<Sky: View, Rest: View>: View {
    /// "Barbell Bench Press", which the bar says once the sky's own has gone up under it.
    private let title: String
    private let light: TrailLight
    private let spacing: CGFloat
    private let sky: (SkyPlace) -> Sky
    private let rest: Rest

    /// - Parameters:
    ///   - title: what the bar says once the sky's own words are under it.
    ///   - spacing: between the parts of the page under the sky.
    public init(
        title: String, light: TrailLight, spacing: CGFloat = Space.s4, @ViewBuilder sky: @escaping (SkyPlace) -> Sky,
        @ViewBuilder rest: () -> Rest
    ) {
        self.title = title
        self.light = light
        self.spacing = spacing
        self.sky = sky
        self.rest = rest()
    }

    public var body: some View {
        GeometryReader { proxy in
            let bars = proxy.safeAreaInsets
            SkyScroll(
                place: SkyPlace(top: bars.top, margin: bars.leading, width: proxy.size.width), light: light,
                spacing: spacing, sky: sky
            ) {
                rest
            }
            .titleOnScroll(title, after: SkyPlace.nameHeight)
            // The sky runs up behind the bar, so the system's own edge would sit over it from the start.
            .scrollEdgeEffectHidden(true, for: .top)
            .ignoresSafeArea(edges: .top)
        }
        .background(Palette.bg)
    }
}

/// The scrolling part of a `SkyPage`, for one of several pages side by side that are told where they are.
public struct SkyScroll<Sky: View, Rest: View>: View {
    private let place: SkyPlace
    private let bottom: CGFloat
    private let light: TrailLight
    private let spacing: CGFloat
    private let onScrolled: (Bool) -> Void
    private let sky: (SkyPlace) -> Sky
    private let rest: Rest

    /// The name has gone up under the bar, which takes over saying it.
    @State private var isScrolled = false

    /// - Parameters:
    ///   - bottom: what the tab bar covers, when nothing else keeps the page's end clear of it.
    ///   - onScrolled: the sky's own words went under the bar, or came back.
    public init(
        place: SkyPlace, bottom: CGFloat = 0, light: TrailLight, spacing: CGFloat = Space.s4,
        onScrolled: @escaping (Bool) -> Void = { _ in }, @ViewBuilder sky: @escaping (SkyPlace) -> Sky,
        @ViewBuilder rest: () -> Rest
    ) {
        self.place = place
        self.bottom = bottom
        self.light = light
        self.spacing = spacing
        self.onScrolled = onScrolled
        self.sky = sky
        self.rest = rest()
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                sky(place)
                page.padding(.top, -SkyPlace.tuck)
            }
        }
        .onScrollGeometryChange(for: Bool.self) { geometry in
            geometry.contentOffset.y + geometry.contentInsets.top > SkyPlace.nameHeight
        } action: { _, scrolled in
            isScrolled = scrolled
            onScrolled(scrolled)
        }
        .clearStatusBar(on: light)
        .overlay(alignment: .top) { bar.padding(.horizontal, -place.margin) }
    }

    private var page: some View {
        VStack(alignment: .leading, spacing: spacing) { rest }
            // Full width from the first frame, before the history is read.
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s4)
            .padding(.bottom, Space.s6 + bottom)
            .background(
                Palette.bg, in: UnevenRoundedRectangle(topLeadingRadius: Radius.xl, topTrailingRadius: Radius.xl))
    }

    /// Behind the name and the buttons once the page scrolls under them.
    private var bar: some View {
        Rectangle().fill(.bar)
            .overlay(alignment: .bottom) { Divider().overlay(Palette.separator) }
            .frame(height: place.top)
            .opacity(isScrolled ? 1 : 0)
            .motion(.fade, value: isScrolled)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
