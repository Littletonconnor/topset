import DesignSystem
import SwiftUI
import Training

/// The three numbers a lifter quotes about a lift, in one card: est. max and
/// the set it came from, the heaviest set, and sessions this year. At
/// accessibility text sizes they stack.
struct BestsTopCard: View {
    let top: LiftBests.Top

    var body: some View {
        Card {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: Space.s3) { figures }
                VStack(alignment: .leading, spacing: Space.s3) { figures }
            }
        }
    }

    @ViewBuilder
    private var figures: some View {
        StatFigure(
            "Est. max", value: loadText(top.e1rmLb, whole: true), unit: WeightUnit.current.symbol,
            detail: "\(top.e1rmSet) · \(day(top.e1rmDate))"
        )
        .frame(maxWidth: .infinity, alignment: .leading)
        StatFigure(
            "Heaviest", value: loadText(top.heaviestLb), unit: "× \(top.heaviestReps)", detail: day(top.heaviestDate)
        )
        .frame(maxWidth: .infinity, alignment: .leading)
        StatFigure("Sessions", value: "\(top.sessions)", detail: top.sessionsAreThisYear ? "this year" : "so far")
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func day(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day())
    }
}
