import Foundation
import Store

/// The first and last day of a new challenge as the lifter picks them. It opens
/// on a full week from today, or four for one lift. Moving the start keeps the
/// length, as Calendar does, and only days the server takes can be picked.
struct ChallengeDates: Equatable {
    /// As the server has them: twelve weeks at most, starting within eight.
    static let mostDays = 84
    static let mostAhead = 56
    /// Strength shows over weeks, so one lift takes two at least.

    private(set) var from: Date
    private(set) var to: Date
    private let today: Date
    private var fewest: Int
    private let calendar: Calendar

    /// - Parameters:
    ///   - days: how many it runs, the first and the last included.
    ///   - fewest: the fewest it can run.
    init(days: Int = 7, fewest: Int = 1, now: Date = .now, calendar: Calendar = .current) {
        self.calendar = calendar
        self.fewest = fewest
        today = calendar.startOfDay(for: now)
        from = today
        to = Self.day(min(max(days, fewest), Self.mostDays) - 1, after: today, calendar)
    }

    /// Four weeks on one lift, and never under two.
    static func lift(days: Int = 28, now: Date = .now, calendar: Calendar = .current) -> ChallengeDates {
        ChallengeDates(days: days, fewest: Race.Kind.lift.fewestDays, now: now, calendar: calendar)
    }

    /// From this week's Monday, which counts what is already done.
    var starts: ClosedRange<Date> {
        let monday = calendar.startOfDay(for: WeekDays(containing: today).interval.start)
        return min(monday, today)...Self.day(Self.mostAhead, after: today, calendar)
    }

    var ends: ClosedRange<Date> {
        max(today, Self.day(fewest - 1, after: from, calendar))...Self.day(Self.mostDays - 1, after: from, calendar)
    }

    /// Moves the whole challenge, as long as it was.
    mutating func start(on date: Date) {
        let length = calendar.dateComponents([.day], from: from, to: to).day ?? 0
        from = Self.held(calendar.startOfDay(for: date), in: starts)
        to = Self.held(Self.day(length, after: from, calendar), in: ends)
    }

    mutating func end(on date: Date) {
        to = Self.held(calendar.startOfDay(for: date), in: ends)
    }

    /// How many it runs, the first and the last included.
    var days: Int { (calendar.dateComponents([.day], from: from, to: to).day ?? 0) + 1 }

    /// The same first day for another kind: its usual length, unless the lifter
    /// picked one of their own, and never under the fewest it can run.
    func changing(from was: Race.Kind, to now: Race.Kind) -> ChallengeDates {
        var dates = self
        dates.fewest = now.fewestDays
        let length = days == was.usualDays ? now.usualDays : max(days, now.fewestDays)
        dates.to = Self.held(Self.day(length - 1, after: from, calendar), in: dates.ends)
        return dates
    }

    /// "2026-12-25" and "2026-12-31", as they are sent.
    var startsOn: String { LocalDate.string(for: from, calendar: calendar) }
    var endsOn: String { LocalDate.string(for: to, calendar: calendar) }

    private static func day(_ days: Int, after date: Date, _ calendar: Calendar) -> Date {
        calendar.date(byAdding: .day, value: days, to: date) ?? date
    }

    private static func held(_ date: Date, in range: ClosedRange<Date>) -> Date {
        min(max(date, range.lowerBound), range.upperBound)
    }
}
