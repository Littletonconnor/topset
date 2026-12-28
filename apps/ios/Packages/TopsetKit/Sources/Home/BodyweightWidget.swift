import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Where is my weight heading? The 7-day average on a scale's dial, with a band
/// for how far it has moved in 4 weeks, and the same in words: the number and the
/// change the page it opens leads with, never one morning's weigh-in.
struct BodyweightWidget: View {
    let data: HomeData
    let onLog: () -> Void

    var body: some View {
        PictureCard(height: WeightDial.size.height, aside: WeightDial.aside) {
            if let trend = data.bodyTrend {
                PictureWords(
                    WidgetType.bodyweight.title,
                    [.init(BodyText.number(.bodyweightLb, trend.average7d), WeightUnit.current.symbol)],
                    detail: Self.detail(trend))
            } else {
                PictureAsk(
                    String(localized: "See which way your weight is heading"),
                    button: String(localized: "Log body weight"), action: onLog)
            }
        } picture: {
            let unit = WeightUnit.current
            WeightDial(
                now: data.bodyTrend.map { unit.fromPounds($0.average7d) },
                from: data.bodyTrend.flatMap { trend in
                    trend.change4w.map { unit.fromPounds(trend.average7d - $0) }
                })
        }
    }

    /// "7-day average" over "Down 1.6 lb in 4 weeks", the second once there are 4 weeks to compare.
    static func detail(_ trend: BodyTrend) -> String {
        let change = trend.change4w.map { BodyText.change(.bodyweightLb, $0) }
        return [String(localized: "7-day average"), change].compactMap { $0 }.joined(separator: "\n")
    }
}
