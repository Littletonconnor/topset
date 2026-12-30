import SwiftUI

/// How a sky is laid out over any page: words at the top, a chart that stands
/// on the ground, and more words on the ground, all over the scenery.
public struct SkyStage<Words: View, Chart: View, Ground: View, Sky: View>: View {
    private let place: SkyPlace
    private let light: TrailLight
    private let height: CGFloat?
    private let startsBesideBar: Bool
    private let words: Words
    private let chart: Chart
    private let ground: Ground
    private let sky: (CGRect) -> Sky

    /// - Parameters:
    ///   - height: the chart's, from under the words to the ground, or nil for a chart as tall as what is in it.
    ///   - startsBesideBar: the first words stand beside the bar's buttons, on a tab with none on the leading side.
    ///   - sky: the scenery, told where the chart is.
    public init(
        place: SkyPlace, light: TrailLight, height: CGFloat?, startsBesideBar: Bool = false,
        @ViewBuilder words: () -> Words,
        @ViewBuilder chart: () -> Chart, @ViewBuilder ground: () -> Ground,
        @ViewBuilder sky: @escaping (CGRect) -> Sky
    ) {
        self.place = place
        self.light = light
        self.height = height
        self.startsBesideBar = startsBesideBar
        self.words = words()
        self.chart = chart()
        self.ground = ground()
        self.sky = sky
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Each in a stack of its own: SwiftUI gives an empty builder no padding and no height, so a page with no
            // words would start under the clock, and one with nothing on the ground would lose it to the page.
            VStack(alignment: .leading, spacing: 0) { words }
                .onSky(light)
                .padding(.horizontal, Space.s5)
                .padding(.top, startsBesideBar ? max(place.top - HitTarget.min, 0) : place.top + Space.s1)
            ZStack { chart }
                .frame(height: height)
                .anchorPreference(key: ChartBounds.self, value: .bounds) { $0 }
            VStack(alignment: .leading, spacing: 0) { ground }
                .padding(.top, Space.s2)
                .padding(.bottom, Space.s4 + SkyPlace.tuck)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .backgroundPreferenceValue(ChartBounds.self) { bounds in
            GeometryReader { proxy in
                if let bounds { sky(proxy.settled(bounds)).padding(.horizontal, -place.margin) }
            }
        }
    }
}

/// Where the chart is in the scene, for the sky behind it.
private nonisolated struct ChartBounds: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = value ?? nextValue()
    }
}
