import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// What the program came to: goals hit, lifts up, and each main lift from start to now.
struct ProgramResultsCard: View {
    let review: WeeklyCheckIn

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s2) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: Self.span(review.weeks)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    Text(verbatim: Self.headline(review.results)).font(.topsetTitle3).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                }
                ForEach(review.results) { result in
                    SideBySide(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: result.name).font(.topsetBody).foregroundStyle(Palette.ink)
                            if let goal = result.goal {
                                Text(verbatim: Self.outcome(goal)).font(.topsetFootnote)
                                    .foregroundStyle(goal.status == .reached ? Palette.statusUp : Palette.ink2)
                            }
                        }
                    } trailing: {
                        Text(verbatim: Self.change(result)).font(.topsetHeadline).monospacedDigit()
                            .foregroundStyle(Palette.ink)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    static func span(_ weeks: Int) -> String {
        weeks == 1 ? String(localized: "In 1 week") : String(localized: "In \(weeks) weeks")
    }

    /// "2 of 4 goals hit, all 4 lifts up"; only the lifts when none has a goal.
    static func headline(_ results: [WeeklyCheckIn.LiftResult]) -> String {
        let up = results.count(where: \.isUp)
        let lifts =
            switch (up, results.count) {
            case (2, 2): String(localized: "both lifts up")
            case (3..., up): String(localized: "all \(up) lifts up")
            default: String(localized: "\(up) of \(results.count) lifts up")
            }
        let goals = results.compactMap(\.goal)
        guard !goals.isEmpty else { return lifts.prefix(1).uppercased() + lifts.dropFirst() }
        let hit = goals.count { $0.status == .reached }
        return String(localized: "\(hit) of \(goals.count) goals hit, \(lifts)")
    }

    /// "240 → 265 × 5", at the same reps.
    static func change(_ result: WeeklyCheckIn.LiftResult) -> String {
        "\(loadText(result.start.loadLb)) → \(CheckInText.set(result.now))"
    }

    /// "Goal hit", or "5 lb short of its goal".
    static func outcome(_ goal: BlockGoalProgress) -> String {
        goal.status == .reached
            ? String(localized: "Goal hit") : String(localized: "\(loadLabel(goal.toGoLb)) short of its goal")
    }
}
