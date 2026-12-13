import Contracts
import Foundation

/// Where today falls in a program: calendar weeks from the Monday of the week
/// it starts in, so a missed session never slides the plan. A program can
/// start on any day; week 1's days before that day are not part of it.
public struct ProgramCalendar: Sendable {
    /// The Monday of week 1.
    public let start: Date
    /// The day the program starts: the Monday of week 1 or a later day that week.
    public let firstDay: Date
    public let weeks: Int
    private let calendar: Calendar

    /// - Parameter startedOn: "2026-12-16", the program's first day.
    public init?(startedOn: String, weeks: Int, calendar: Calendar = .current) {
        let parts = startedOn.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3,
            let firstDay = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
        else { return nil }
        self.firstDay = firstDay
        start = Self.monday(onOrBefore: firstDay, calendar: calendar)
        self.weeks = weeks
        self.calendar = calendar
    }

    /// 1-based. Below 1 before the program starts, above `weeks` after it ends.
    public func week(of date: Date) -> Int {
        let days = calendar.dateComponents([.day], from: start, to: calendar.startOfDay(for: date)).day ?? 0
        return Int((Double(days) / 7).rounded(.down)) + 1
    }

    /// False before the first day: the program is planned but not running yet.
    public func hasStarted(now: Date = .now) -> Bool {
        calendar.startOfDay(for: now) >= firstDay
    }

    /// True for a date on or after the first day: week 1's days before it are not the program's.
    public func isInProgram(_ date: Date) -> Bool {
        calendar.startOfDay(for: date) >= firstDay && week(of: date) <= weeks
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

    /// The Monday on or before a date.
    public static func monday(onOrBefore date: Date, calendar: Calendar = .current) -> Date {
        let day = calendar.startOfDay(for: date)
        let back = (calendar.component(.weekday, from: day) + 5) % 7
        return calendar.date(byAdding: .day, value: -back, to: day) ?? day
    }

    /// Where a new program starts by default: today when one of its days falls
    /// today, so a program built on a training day runs at once; else next Monday.
    public static func defaultStart(for days: [ProgramDay], now: Date = .now, calendar: Calendar = .current) -> Date {
        let today = calendar.startOfDay(for: now)
        let todays = Weekday.allCases[(calendar.component(.weekday, from: today) + 5) % 7]
        return days.contains { $0.weekday == todays } ? today : nextMonday(after: today, calendar: calendar)
    }

    /// The first planned day on or after the program's first day, and its date.
    public func firstSession(in days: [ProgramDay]) -> (day: ProgramDay, date: Date)? {
        for offset in 0..<7 {
            guard let date = calendar.date(byAdding: .day, value: offset, to: firstDay) else { continue }
            let planned = weekday(of: date)
            if let day = days.first(where: { $0.weekday == planned }) { return (day, date) }
        }
        return nil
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
