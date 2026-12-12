import Contracts
import Foundation

/// Where today falls in a program: calendar weeks from its first Monday, so a
/// missed session never slides the plan.
public struct ProgramCalendar: Sendable {
    /// The Monday of week 1.
    public let start: Date
    public let weeks: Int
    private let calendar: Calendar

    /// - Parameter startedOn: "2026-11-30", a Monday.
    public init?(startedOn: String, weeks: Int, calendar: Calendar = .current) {
        let parts = startedOn.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3,
            let start = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
        else { return nil }
        self.start = start
        self.weeks = weeks
        self.calendar = calendar
    }

    /// 1-based. Below 1 before the program starts, above `weeks` after it ends.
    public func week(of date: Date) -> Int {
        let days = calendar.dateComponents([.day], from: start, to: calendar.startOfDay(for: date)).day ?? 0
        return Int((Double(days) / 7).rounded(.down)) + 1
    }

    /// True before week 1's Monday: the program is planned but not running yet.
    public func hasStarted(now: Date = .now) -> Bool {
        week(of: now) >= 1
    }

    /// The week to show: today's, held inside the program.
    public func currentWeek(now: Date = .now) -> Int {
        min(max(1, week(of: now)), weeks)
    }

    /// From the Monday of week 1 to the end of the last week: the span to
    /// fetch workouts for, so a screen never loads all history.
    public var interval: DateInterval {
        let end = calendar.date(byAdding: .day, value: weeks * 7, to: start) ?? start
        return DateInterval(start: start, end: max(start, end))
    }

    /// The date a weekday falls on in a program week.
    public func date(week: Int, weekday: Weekday) -> Date {
        calendar.date(byAdding: .day, value: (week - 1) * 7 + weekday.number - 1, to: start) ?? start
    }

    public func weekday(of date: Date) -> Weekday {
        // Calendar weekdays run Sunday = 1 to Saturday = 7.
        let value = calendar.component(.weekday, from: date)
        return Weekday.allCases[(value + 5) % 7]
    }

    /// The next Monday on or after a date, as a program's start.
    public static func nextMonday(after date: Date = .now, calendar: Calendar = .current) -> Date {
        let day = calendar.startOfDay(for: date)
        let value = calendar.component(.weekday, from: day)
        let ahead = (9 - value) % 7
        return calendar.date(byAdding: .day, value: ahead, to: day) ?? day
    }

    /// The day planned for a date, else the next planned day after it this week.
    public static func day(for date: Date, in days: [ProgramDay], calendar: ProgramCalendar) -> ProgramDay? {
        let today = calendar.weekday(of: date)
        let dated = days.filter { $0.weekday != nil }
        return dated.first { $0.weekday == today }
            ?? dated.filter { ($0.weekday ?? .sun) > today }.min { ($0.weekday ?? .sun) < ($1.weekday ?? .sun) }
            ?? days.first
    }
}
