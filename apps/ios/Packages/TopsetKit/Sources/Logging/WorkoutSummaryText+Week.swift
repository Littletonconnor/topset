import Foundation
import Store

/// The week a workout fills and the lifetime count it reaches, for the ground and the big line of Workout complete.
extension WorkoutSummaryText {
    struct Week: Equatable {
        /// "3 of 4 this week", "2 days this week".
        var short: String
        /// What closes the week, or the deload's reason, said to VoiceOver after
        /// the count. Nil once there is nothing to add.
        var line: String?
        /// "Next: Lower A, Wednesday", or "Next: Lower A" on any days.
        var next: String?
    }

    static func nextWorkout(_ next: FinishWeek.NextWorkout) -> String {
        let easy = next.isEasy ? String(localized: ". Two sets of each lift again.") : ""
        guard let date = next.date else { return String(localized: "Next: \(next.name)") + easy }
        return String(localized: "Next: \(next.name), \(date.formatted(.dateTime.weekday(.wide)))") + easy
    }

    /// The workout counts that get their own moment.
    static let milestones = [10, 25, 50, 100, 250, 500, 1000]

    /// "100 workouts" with the next one to aim for, when this workout reaches a milestone.
    static func milestone(_ lifetime: Int) -> Hero? {
        guard milestones.contains(lifetime) else { return nil }
        let next = milestones.first { $0 > lifetime }
        return Hero(title: "\(lifetime.formatted()) workouts", detail: next.map { "Next: \($0.formatted())" })
    }

    /// The days lifted against the days planned, in the coach's words for where the week stands.
    static func week(_ week: FinishWeek) -> Week {
        let lifted = week.lifted
        guard let planned = week.planned else {
            return Week(
                short: lifted == 1 ? "1 day this week" : "\(lifted) days this week", line: nil,
                next: week.next.map(nextWorkout))
        }
        // Days past the plan don't pad the week: it is the plan kept, not a streak.
        let shown = min(lifted, planned)
        let short = "\(shown) of \(planned) this week"
        return Week(
            short: short, line: line(week, planned: planned), next: week.next.map(nextWorkout))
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
}
