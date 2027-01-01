import Contracts
import Foundation

/// Where today falls in a program: whole weeks from the day it starts, so a
/// missed session never slides the plan. A program can start on any day, and
/// its weeks run 7 days from it: a Sunday start runs Sunday to Saturday.
///
/// A program stopped and picked up again runs in pieces: weeks 1 to 3 from its
/// first day, then week 3 again from the day it resumed, its weeks now running
/// from that weekday. The days it was stopped belong to no week.
public struct ProgramCalendar: Sendable {
    /// One stretch of weeks: week `week` starts on `from`, and it ran through `until`.
    public struct Run: Sendable, Equatable {
        public let from: Date
        public let week: Int
        /// The last day it ran, or nil for the run going on now.
        public let until: Date?
        /// Its first week is an easy one, after a long break.
        public var isEasy = false
    }

    /// Where week 1 would have started had the run going on now run from it:
    /// the first day itself for a program that never stopped.
    public let start: Date
    /// The day the program first started.
    public var firstDay: Date { runs.first?.from ?? start }
    public let weeks: Int
    /// Oldest first; one for a program that never stopped.
    public let runs: [Run]
    let calendar: Calendar

    /// - Parameter startedOn: "2026-12-16", the program's first day.
    /// - Parameter resumes: each time it picked up again after a stop.
    public init?(startedOn: String, weeks: Int, resumes: [ProgramResume] = [], calendar: Calendar = .current) {
        guard let firstDay = Self.day(startedOn, calendar: calendar) else { return nil }
        var runs: [Run] = []
        var from = firstDay
        var week = 1
        var isEasy = false
        for resume in resumes.sorted(by: { $0.resumedOn < $1.resumedOn }) {
            guard let stopped = Self.day(resume.stoppedOn, calendar: calendar),
                let resumed = Self.day(resume.resumedOn, calendar: calendar)
            else { continue }
            runs.append(Run(from: from, week: week, until: stopped, isEasy: isEasy))
            from = resumed
            week = max(1, resume.week)
            isEasy = resume.easy
        }
        runs.append(Run(from: from, week: week, until: nil, isEasy: isEasy))
        self.runs = runs
        start = calendar.date(byAdding: .day, value: -7 * (week - 1), to: from) ?? from
        self.weeks = weeks
        self.calendar = calendar
    }

    private static func day(_ localDate: String, calendar: Calendar) -> Date? {
        let parts = localDate.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3,
            let date = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
        else { return nil }
        return calendar.startOfDay(for: date)
    }

    /// 1-based. Below 1 before the program starts, above `weeks` after it ends.
    /// A day of an earlier run counts in that run's weeks.
    public func week(of date: Date) -> Int {
        let day = calendar.startOfDay(for: date)
        let run = runs.count == 1 || day < firstDay ? runs[0] : runs.last(where: { $0.from <= day }) ?? runs[0]
        let days = calendar.dateComponents([.day], from: run.from, to: day).day ?? 0
        return Int((Double(days) / 7).rounded(.down)) + run.week
    }

    /// True for a day after a stop and before the program picked up again.
    public func isStopped(on date: Date) -> Bool {
        let day = calendar.startOfDay(for: date)
        guard let run = runs.last(where: { $0.from <= day }), let until = run.until else { return false }
        return day > until
    }

    /// False before the first day: the program is planned but not running yet.
    public func hasStarted(now: Date = .now) -> Bool {
        calendar.startOfDay(for: now) >= firstDay
    }

    /// True for a date from the first day to the end of the last week, outside a stop.
    public func isInProgram(_ date: Date) -> Bool {
        calendar.startOfDay(for: date) >= firstDay && !isStopped(on: date) && week(of: date) <= weeks
    }

    /// The week to show: today's, held inside the program.
    public func currentWeek(now: Date = .now) -> Int {
        min(max(1, week(of: now)), weeks)
    }

    /// From the first day to the end of the last week: the span to
    /// fetch workouts for, so a screen never loads all history.
    public var interval: DateInterval {
        let end = calendar.date(byAdding: .day, value: weeks * 7, to: start) ?? start
        return DateInterval(start: firstDay, end: max(firstDay, end))
    }

    /// The date a weekday falls on in a program week.
    public func date(week: Int, weekday: Weekday) -> Date {
        let first = firstDate(week: week)
        let offset = (weekday.number - self.weekday(of: first).number + 7) % 7
        return calendar.date(byAdding: .day, value: offset, to: first) ?? first
    }

    /// The first day of a program week, in the latest run that holds it.
    public func firstDate(week: Int) -> Date {
        let run = runs.last(where: { $0.week <= week }) ?? runs[0]
        return calendar.date(byAdding: .day, value: (week - run.week) * 7, to: run.from) ?? run.from
    }

    /// The last day of a program week.
    public func lastDate(week: Int) -> Date {
        let first = firstDate(week: week)
        return calendar.date(byAdding: .day, value: 6, to: first) ?? first
    }

    /// The program week a date falls in, midnight to midnight seven days on.
    /// Nil before the program starts, after it ends and while it is stopped.
    public func weekInterval(containing date: Date) -> DateInterval? {
        guard isInProgram(date) else { return nil }
        let first = firstDate(week: week(of: date))
        guard let end = calendar.date(byAdding: .day, value: 7, to: first) else { return nil }
        return DateInterval(start: first, end: end)
    }

    /// Days from the start of a program week to a weekday: 0 for the weekday the
    /// program started on, or picked up again on.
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

extension ProgramCalendar {
    /// Whether a workout is planned on a date: one of the program's weekdays, within its weeks.
    /// - Parameter changes: what each week changed, by its days.
    public func plans(_ date: Date, days: [ProgramDay], changes: [WeekDay: DatedChange.Kind]) -> Bool {
        !planned(on: date, days: days, changes: changes).isEmpty
    }

    /// The program's days planned on a date, each in its week, in the program's order.
    /// A day rested or moved that week leaves its date, and one moved is planned on its new one.
    public func planned(on date: Date, days: [ProgramDay], changes: [WeekDay: DatedChange.Kind]) -> [WeekDay] {
        let (week, weekday, date) = (week(of: date), weekday(of: date), startOfDay(date))
        let movedHere = changes.filter { $0.value == .moved(date) }.keys
        return days.flatMap { day -> [WeekDay] in
            let moved = movedHere.filter { $0.dayKey == day.dayKey }.sorted { $0.week < $1.week }
            let own = WeekDay(week: week, dayKey: day.dayKey)
            guard day.weekday == weekday, (1...max(1, weeks)).contains(week), !moved.contains(own) else { return moved }
            return switch changes[own] {
            case .rest, .moved: moved
            case .changed, nil: moved + [own]
            }
        }
    }

    /// One of the program's days in one of its weeks.
    public struct WeekDay: Hashable, Sendable {
        public let week: Int
        public let dayKey: String

        public init(week: Int, dayKey: String) {
            self.week = week
            self.dayKey = dayKey
        }
    }
}
