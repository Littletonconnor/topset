import DesignSystem
import Foundation
import Store

/// The week a workout fills and the lifetime count it reaches, for Workout
/// complete. A best, a milestone or a gain gets the moment's card; the week
/// always follows in its own section, and leads when there is no moment.
extension WorkoutSummaryText {
    /// The week this workout fed, drawn as Home draws it: the seven discs,
    /// with the count beside its label.
    struct Week: Equatable {
        var days: [WeekRowDay]
        /// "3 of 4 days", "4 of 4 · done", "2 days this week".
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
    static func milestone(_ lifetime: Int) -> Moment? {
        guard milestones.contains(lifetime) else { return nil }
        let next = milestones.first { $0 > lifetime }
        return Moment(
            kind: .milestone, title: "\(lifetime) workouts",
            lines: next.map { ["Next: \($0.formatted())."] } ?? [], picture: .plate(lifetime))
    }

    /// The days lifted against the days planned, in the coach's words for where the week stands.
    static func week(_ week: FinishWeek) -> Week {
        let lifted = week.lifted
        let days = discs(week)
        guard let planned = week.planned else {
            return Week(
                days: days, short: lifted == 1 ? "1 day this week" : "\(lifted) days this week", line: nil,
                next: week.next.map(nextWorkout))
        }
        // Days past the plan don't pad the week: it is the plan kept, not a streak.
        let shown = min(lifted, planned)
        let short = lifted >= planned ? "\(shown) of \(planned) · done" : "\(shown) of \(planned) days"
        return Week(
            days: days, short: short, line: line(week, planned: planned), next: week.next.map(nextWorkout))
    }

    /// The week's days as Home's discs: a day before today is past.
    private static func discs(_ week: FinishWeek) -> [WeekRowDay] {
        let today = week.days.firstIndex(where: \.isToday)
        return week.days.enumerated().map { index, day in
            WeekRowDay(
                date: day.date, letter: day.letter, isToday: day.isToday, past: today.map { index < $0 } ?? false,
                lifted: day.lifted, planned: day.planned)
        }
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
