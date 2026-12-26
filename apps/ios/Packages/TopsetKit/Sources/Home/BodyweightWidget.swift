import Contracts
import DesignSystem
import Foundation
import SwiftUI
import Training

/// Where is my weight heading? The latest weigh-in on a scale's dial, with a
/// band for how far it has moved, and the same in words: "Down 2.1 lb since Nov 28".
struct BodyweightWidget: View {
    let data: HomeData
    let onLog: () -> Void

    var body: some View {
        PictureCard(height: WeightDial.size.height, aside: WeightDial.aside) {
            if let latest = data.weighIns.last {
                PictureWords(
                    WidgetType.bodyweight.title, [.init(Self.oneDecimal(latest), WeightUnit.current.symbol)],
                    detail: verdict?.words)
            } else {
                PictureAsk(
                    String(localized: "See which way your weight is heading"),
                    button: String(localized: "Log body weight"), action: onLog)
            }
        } picture: {
            let unit = WeightUnit.current
            WeightDial(
                now: data.weighIns.last.map { unit.fromPounds($0) },
                from: verdict == nil ? nil : data.weighIns.first.map { unit.fromPounds($0) })
        }
    }

    private var verdict: Verdict? { Self.verdict(data.weighIns, since: data.weighInsSince) }

    /// "Down 2.1 lb since Nov 28", or "Steady since Nov 28" inside a pound.
    /// Grey either way: whether a change is good depends on the lifter's goal.
    static func verdict(_ weighIns: [Double], since: Date?) -> Verdict? {
        guard let first = weighIns.first, let last = weighIns.last, weighIns.count > 2 else { return nil }
        let change = last - first
        let day =
            since.map { " " + String(localized: "since \($0.formatted(.dateTime.month(.abbreviated).day()))") } ?? ""
        if abs(change) < 1 { return .neutral(String(localized: "Steady") + day) }
        let amount = "\(oneDecimal(abs(change))) \(WeightUnit.current.symbol)"
        return .neutral((change > 0 ? String(localized: "Up \(amount)") : String(localized: "Down \(amount)")) + day)
    }

    /// A bodyweight in the lifter's unit to one decimal: "182.4".
    static func oneDecimal(_ pounds: Double) -> String {
        WeightUnit.current.fromPounds(pounds).formatted(.number.precision(.fractionLength(1)))
    }
}
