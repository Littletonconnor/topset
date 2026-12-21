import Foundation
import Store

/// The week a workout fills and the lifetime count it reaches, for the
/// moment on Workout complete. Every workout gets a moment: a best or a
/// gain leads, else a workout milestone, else the week itself.
extension WorkoutSummaryText {
    /// The week in the moment: the one big number, its unit and the line under it.
    struct Week: Equatable {
        var days: [FinishWeek.Day]
        /// "3", the days lifted.
        var number: String
        /// "of 4 days", "days this week".
        var unit: String
        /// What closes the week, or the deload's reason. Nil once there is nothing to add.
        var line: String?
        /// "4 of 4 · done", for the compact strip under a best or a milestone.
        var short: String
    }

    /// The workout counts that get their own moment.
    static let milestones = [10, 25, 50, 100, 250, 500, 1000]

    /// "100 workouts" with the next one to aim for, when this workout reaches a milestone.
    static func milestone(_ lifetime: Int) -> Moment? {
        guard milestones.contains(lifetime) else { return nil }
        let next = milestones.first { $0 > lifetime }
        return Moment(
            kind: .milestone, title: "\(lifetime) workouts",
            lines: next.map { ["Next: \($0.formatted())."] } ?? [])
    }

    /// The days lifted against the days planned, in the coach's words for where the week stands.
    static func week(_ week: FinishWeek) -> Week {
        let lifted = week.lifted
        guard let planned = week.planned else {
            return Week(
                days: week.days, number: "\(lifted)", unit: lifted == 1 ? "day this week" : "days this week",
                line: nil, short: lifted == 1 ? "1 day this week" : "\(lifted) days this week")
        }
        // Days past the plan don't pad the week: it is the plan kept, not a streak.
        let shown = min(lifted, planned)
        let short = lifted >= planned ? "\(shown) of \(planned) · done" : "\(shown) of \(planned) days"
        return Week(
            days: week.days, number: "\(shown)", unit: "of \(planned) days", line: line(week, planned: planned),
            short: short)
    }

    /// "Week done.", "Deload day 2 of 3. Lighter on purpose.", "One more on Saturday closes the week."
    private static func line(_ week: FinishWeek, planned: Int) -> String? {
        let lifted = week.lifted
        if week.deload { return "Deload day \(min(lifted, planned)) of \(planned). Lighter on purpose." }
        if lifted >= planned { return "Week done." }
        let left = planned - lifted
        let ahead = week.plannedAhead
        if left == 1, let next = ahead.first {
            return "One more on \(next.date.formatted(.dateTime.weekday(.wide))) closes the week."
        }
        return left == 1 ? "One more closes the week." : "\(left) more close the week."
    }

    /// "Workout 147 · 58:12 · 15 sets · 5 lifts".
    static func meta(_ result: WorkoutResult, lifetime: Int?) -> String {
        guard let lifetime, lifetime > 0 else { return meta(result) }
        return "Workout \(lifetime.formatted()) · \(meta(result))"
    }
}
