import Contracts
import Foundation

/// Where today falls in a program: whole weeks from the day it starts, so a
/// missed session never slides the plan. A program can start on any day, and
/// its weeks run 7 days from it: a Sunday start runs Sunday to Saturday.
public struct ProgramCalendar: Sendable {
    /// The first day of week 1, the day the program starts.
    public let start: Date
    /// The day the program starts; the same day as `start`.
    public var firstDay: Date { start }
    public let weeks: Int
    let calendar: Calendar

    /// - Parameter startedOn: "2026-12-16", the program's first day.
    public init?(startedOn: String, weeks: Int, calendar: Calendar = .current) {
        let parts = startedOn.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3,
            let firstDay = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
        else { return nil }
        start = calendar.startOfDay(for: firstDay)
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

    /// True for a date from the first day to the end of the last week.
    public func isInProgram(_ date: Date) -> Bool {
        calendar.startOfDay(for: date) >= start && week(of: date) <= weeks
    }

    /// The week to show: today's, held inside the program.
    public func currentWeek(now: Date = .now) -> Int {
        min(max(1, week(of: now)), weeks)
    }

    /// From the first day to the end of the last week: the span to
    /// fetch workouts for, so a screen never loads all history.
    public var interval: DateInterval {
        let end = calendar.date(byAdding: .day, value: weeks * 7, to: start) ?? start
        return DateInterval(start: start, end: max(start, end))
    }

    /// The date a weekday falls on in a program week.
    public func date(week: Int, weekday: Weekday) -> Date {
        calendar.date(byAdding: .day, value: (week - 1) * 7 + offset(of: weekday), to: start) ?? start
    }

    /// The first day of a program week.
    public func firstDate(week: Int) -> Date {
        calendar.date(byAdding: .day, value: (week - 1) * 7, to: start) ?? start
    }

    /// The last day of a program week.
    public func lastDate(week: Int) -> Date {
        calendar.date(byAdding: .day, value: (week - 1) * 7 + 6, to: start) ?? start
    }

    /// Days from the start of a program week to a weekday: 0 for the weekday the program started on.
    public func offset(of weekday: Weekday) -> Int {
        (weekday.number - self.weekday(of: start).number + 7) % 7
    }

    /// Days in the order they fall in a program week, from its first day;
    /// days with no weekday keep their order at the end.
    public func inWeekOrder(_ days: [ProgramDay]) -> [ProgramDay] {
        days.enumerated()
            .sorted { first, second in
                let left = first.element.weekday.map(offset) ?? 7
                let right = second.element.weekday.map(offset) ?? 7
                return left == right ? first.offset < second.offset : left < right
            }
            .map(\.element)
    }

    public func weekday(of date: Date) -> Weekday {
        // Calendar weekdays run Sunday = 1 to Saturday = 7.
        let value = calendar.component(.weekday, from: date)
        return Weekday.allCases[(value + 5) % 7]
    }

    /// True for a program on any days: no day has a weekday, so the days run in
    /// order on whichever days the lifter trains.
    public static func runsOnAnyDays(_ days: [ProgramDay]) -> Bool {
        !days.isEmpty && days.allSatisfy { $0.weekday == nil }
    }

    /// Where a new program starts by default: today when one of its days falls
    /// today, or when it runs on any days, so it runs at once; else next Monday.
    public static func defaultStart(for days: [ProgramDay], now: Date = .now, calendar: Calendar = .current) -> Date {
        let today = calendar.startOfDay(for: now)
        if runsOnAnyDays(days) { return today }
        let todays = Weekday.allCases[(calendar.component(.weekday, from: today) + 5) % 7]
        return days.contains { $0.weekday == todays } ? today : nextMonday(after: today, calendar: calendar)
    }

    /// The first planned day on or after the program's first day, and its date.
    public func firstSession(in days: [ProgramDay]) -> (day: ProgramDay, date: Date)? {
        if Self.runsOnAnyDays(days) { return days.first.map { ($0, firstDay) } }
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

    /// The day planned for a date, else the next planned day after it this program week.
    public static func day(for date: Date, in days: [ProgramDay], calendar: ProgramCalendar) -> ProgramDay? {
        let today = calendar.offset(of: calendar.weekday(of: date))
        let dated = days.compactMap { day in day.weekday.map { (day: day, offset: calendar.offset(of: $0)) } }
        return dated.first { $0.offset == today }?.day
            ?? dated.filter { $0.offset > today }.min { $0.offset < $1.offset }?.day
            ?? days.first
    }
}
