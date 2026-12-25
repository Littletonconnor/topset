import Foundation
import Store
import Training

/// How often a lift or a kind of cardio was done over a range: "48 of 51 weeks" and "56 workouts".
/// A count of weeks, never a streak, so a week off costs nothing.
nonisolated struct LiftFrequency: Hashable, Sendable {
    /// "48", or "2" while there are too few weeks to count.
    let value: String
    /// "of 51 weeks", or "workouts".
    let unit: String
    /// "56 workouts", "Every Monday", "Both on a Monday".
    let detail: String
    /// There are enough weeks to count them.
    let countsWeeks: Bool

    /// Weeks before how many of them were trained says anything.
    static let countsWeeksFrom = 3
    /// Calendar weekdays, 1 = Sunday.
    static let weekdays = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]

    /// - Parameters:
    ///   - history: every workout with the lift.
    ///   - start: the range's first day; weeks before the first workout ever don't count.
    init(_ history: ExerciseHistory, since start: Date, now: Date = .now, calendar: Calendar = .iso) {
        self.init(history.sessions.map(\.date), of: .workout, since: start, now: now, calendar: calendar)
    }

    /// - Parameters:
    ///   - all: the day of every one, newest first.
    ///   - noun: what one is called: a workout, a ride, a class.
    init(_ all: [Date], of noun: SessionNoun, since start: Date, now: Date = .now, calendar: Calendar = .iso) {
        let dates = all.filter { $0 >= start }
        let done = Set(dates.compactMap { calendar.dateInterval(of: .weekOfYear, for: $0)?.start })
        let first = max(start, all.last ?? now)
        let weeks = Self.weeks(from: first, to: now, done: done, calendar: calendar)
        let count = dates.count
        let days = Set(dates.map { calendar.component(.weekday, from: $0) })
        let only = days.count == 1 ? days.first.map { Self.weekdays[$0 - 1] } : nil
        countsWeeks = weeks >= Self.countsWeeksFrom
        guard countsWeeks else {
            value = "\(count)"
            unit = noun.word(count)
            detail = Self.early(dates, only: only, weeks: done.count)
            return
        }
        value = "\(done.count)"
        unit = String(localized: "of \(weeks) weeks")
        if let only, done.count == weeks, count == weeks {
            detail = String(localized: "Every \(only)")
        } else {
            detail = noun.count(count)
        }
    }

    /// Weeks from `first` through this one. The two at the ends may be part weeks, so
    /// each counts only once the lift is done in it.
    private static func weeks(from first: Date, to now: Date, done: Set<Date>, calendar: Calendar) -> Int {
        guard let opening = calendar.dateInterval(of: .weekOfYear, for: first)?.start,
            let current = calendar.dateInterval(of: .weekOfYear, for: now)?.start
        else { return 0 }
        let before = calendar.dateComponents([.weekOfYear], from: opening, to: current).weekOfYear ?? 0
        let whole = max(before - 1, 0)
        return whole + (before > 0 && done.contains(opening) ? 1 : 0) + (done.contains(current) ? 1 : 0)
    }

    /// The first weeks: which day it was, or over how many weeks.
    private static func early(_ dates: [Date], only: String?, weeks: Int) -> String {
        guard let latest = dates.first else { return "" }
        if dates.count == 1 { return latest.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()) }
        if dates.count == 2, weeks == 2, let only { return String(localized: "Both on a \(only)") }
        return weeks == 1 ? String(localized: "In one week") : String(localized: "In \(weeks) weeks")
    }
}
