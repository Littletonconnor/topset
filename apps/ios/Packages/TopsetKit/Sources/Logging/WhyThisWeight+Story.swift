import DesignSystem
import Foundation
import Store
import Training

/// What the Why this weight sheet shows: one picture of where the weight is
/// going, today's step in a line, the reason, and what moves it next.
extension WhyThisWeight {
    struct Story: Hashable {
        enum Picture: Hashable {
            /// Stacks of plates side by side; the ones in `ahead`, counted from 1, are still to come.
            case climb([PercentWeeks.Week], ahead: Set<Int>)
            /// The lifter beside today's weight.
            case lift(loadLb: Double?)
        }

        /// "Today" and "195 lb × 6–8".
        struct Row: Hashable {
            let label: String
            let value: String
        }

        let picture: Picture
        let title: String
        var line: String?
        var rows: [Row] = []
        /// What else is true of the lift today: still settling in, set up on blocks.
        var notes: [Part] = []
    }

    /// Nil when there's nothing to say; `LiveWorkoutScreen.hasWhy` then leaves it off the menu.
    static func story(_ facts: Facts) -> Story? {
        guard let parts = parts(facts) else { return nil }
        if let story = percentStory(facts) { return story }
        if let story = climbStory(facts) { return story }
        if let story = firstStory(facts) { return story }
        guard let lead = parts.first(where: { $0.reason != nil }) ?? parts.first else { return nil }
        let line = [lead.reason, lead.detail].compactMap(\.self).joined(separator: " ")
        return Story(
            picture: .lift(loadLb: facts.todayLb), title: title(lead, facts), line: line, rows: today(facts),
            notes: parts.filter { $0 != lead })
    }

    /// The part's own title, or the weight itself for a line from somewhere else: a program, or an AI.
    private static func title(_ lead: Part, _ facts: Facts) -> String {
        guard lead.title == targetTitle, let load = facts.todayLb, load > 0 else { return lead.title }
        return String(localized: "\(plus(facts))\(loadLabel(load)) today")
    }

    /// Topset's first guess at a lift with nothing logged, and what today's sets do with it.
    private static func firstStory(_ facts: Facts) -> Story? {
        guard facts.learning == .finding, facts.lastLb == nil else { return nil }
        guard facts.reason != MaxText.firstWorkout else {
            return Story(
                picture: .lift(loadLb: facts.todayLb), title: String(localized: "Find your max"), line: facts.reason,
                notes: blocks(facts))
        }
        guard facts.hasLoad else {
            return Story(
                picture: .lift(loadLb: nil), title: String(localized: "Pick your first weight"),
                line: firstPick(facts), notes: blocks(facts))
        }
        return Story(
            picture: .lift(loadLb: facts.todayLb), title: guessTitle(facts), line: rateEachSet(facts.effort),
            rows: today(facts)
                + [.init(label: String(localized: "Next time"), value: String(localized: "Set by today's sets"))],
            notes: blocks(facts))
    }

    /// "Today" and "195 lb × 6–8"; empty for a lift whose sets differ, or with no weight to show.
    static func today(_ facts: Facts) -> [Story.Row] {
        guard !facts.setBySet, let load = facts.todayLb, load > 0 else { return [] }
        let reps = facts.reps.map { " × \(WorkoutSummaryText.range($0))" } ?? ""
        return [.init(label: String(localized: "Today"), value: "\(plus(facts))\(loadLabel(load))\(reps)")]
    }

    /// Weight added to a pull-up or a dip reads "+25".
    static func plus(_ facts: Facts) -> String { facts.addsWeight ? "+" : "" }

    static func blocks(_ facts: Facts) -> [Part] { facts.onBlocks ? [onBlocksPart] : [] }
}
