import DesignSystem
import SwiftUI

/// How a sky is laid out over any page: words at the top, a chart that stands
/// on the ground, and more words on the ground, all over the scenery.
struct SkyStage<Words: View, Chart: View, Ground: View>: View {
    let place: SkyPlace
    let light: TrailLight
    /// The chart's height, from under the words to the ground.
    let height: CGFloat
    @ViewBuilder let words: Words
    @ViewBuilder let chart: Chart
    @ViewBuilder let ground: Ground
    /// The scenery, told where the chart is.
    let sky: (CGRect) -> LiftSky

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            words
                .foregroundStyle(light.ink)
                .padding(.horizontal, Space.s5)
                .padding(.top, place.top + Space.s1)
            chart
                .frame(height: height)
                .anchorPreference(key: ChartBounds.self, value: .bounds) { $0 }
            ground
                .padding(.top, Space.s2)
                .padding(.bottom, Space.s4 + SkyPlace.tuck)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .backgroundPreferenceValue(ChartBounds.self) { bounds in
            GeometryReader { proxy in
                if let bounds { sky(proxy[bounds]).padding(.horizontal, -place.margin) }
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
