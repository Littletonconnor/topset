import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// The top of Body once there is a weigh-in: the average and the lifter's own
/// scale in one card, the hand at the weight now and a band from where it was.
/// The scale runs off the card's corner beside the number. At the largest text
/// sizes the number takes the row.
struct WeightHero: View {
    let trend: BodyTrend
    let lastLogged: Date
    /// In pounds.
    let now: Double
    /// Where the band starts; nil before there is an earlier weight.
    let from: Double?

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        BodyHero(kind: .bodyweightLb, trend: trend, lastLogged: lastLogged)
            .padding(.leading, Space.s4)
            .padding(.trailing, typeSize.isAccessibilitySize ? Space.s4 : WeightDial.aside)
            .padding(.vertical, Space.s4)
            .frame(minHeight: WeightDial.size.height, alignment: .topLeading)
            .background(alignment: .bottomTrailing) {
                if !typeSize.isAccessibilitySize { WeightDial(now: shown(now), from: from.map(shown)) }
            }
            .clipped()
    }

    private func shown(_ pounds: Double) -> Double { WeightUnit.current.fromPounds(pounds) }
}

extension WeightHero {
    /// Without a goal: this week's average, and the band from the one 4 weeks ago.
    init(trend: BodyTrend, lastLogged: Date) {
        self.init(
            trend: trend, lastLogged: lastLogged, now: trend.average7d,
            from: trend.change4w.map { trend.average7d - $0 })
    }
}
