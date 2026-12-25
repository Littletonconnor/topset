import Contracts
import Foundation
import SwiftData

/// The days a workout reminder is due, read from the week as it will run: a
/// day moved this week reminds on its new date, and a rest day or a day already
/// done doesn't. With no program, or one on any days, the lifter's training
/// days say when.
public struct WorkoutReminderPlan: Sendable {
    /// One reminder: when it fires, and the program day it is for, when there is one.
    public struct Reminder: Equatable, Sendable {
        public var at: Date
        public var day: String?
        /// How long it takes with two sets of each lift, on the one reminder after two weeks away.
        public var easyMinutes: Int?

        public init(at: Date, day: String?, easyMinutes: Int? = nil) {
            self.at = at
            self.day = day
            self.easyMinutes = easyMinutes
        }
    }

    /// The running program: its days, calendar, changed weeks and finished workouts.
    public struct Running: Sendable {
        var days: [ProgramDay]
        var calendar: ProgramCalendar
        var changes: [DatedChange]
        var log: ProgramLog

        public init(days: [ProgramDay], calendar: ProgramCalendar, changes: [DatedChange], log: ProgramLog) {
            self.days = days
            self.calendar = calendar
            self.changes = changes
            self.log = log
        }

        /// The week's days with no workout yet, in the program's order.
        func toDo(week: Int) -> [ProgramDay] {
            let done = calendar.done(week: week, days: days, log: log)
            return days.filter { done[$0.dayKey] == nil }
        }
    }

    /// How far ahead reminders are set each time the app leaves the screen:
    /// one a day at most, well under the 64 iOS keeps for an app.
    public static let daysAhead = 28

    var program: Running?
    /// The program that takes over on its first day.
    var waiting: Running?
    /// The weekdays the lifter said they train.
    var trainingDays: [Weekday]
    /// Minutes after midnight, and on Saturday and Sunday when they differ.
    var minutes: Int
    var weekendMinutes: Int?
    /// Where the reminders stop if the lifter doesn't train again.
    var comeback: Comeback?

    public init(
        program: Running?, waiting: Running? = nil, trainingDays: [Weekday], minutes: Int, weekendMinutes: Int? = nil,
        comeback: Comeback? = nil
    ) {
        self.program = program
        self.waiting = waiting
        self.trainingDays = trainingDays
        self.minutes = minutes
        self.weekendMinutes = weekendMinutes
        self.comeback = comeback
    }

    /// The reminders from `now` on, in order.
    /// - Parameter trainedToday: a workout is already logged today.
    public func reminders(now: Date, trainedToday: Bool, calendar: Calendar = .current) -> [Reminder] {
        // On any days, each week's days still to do, handed out in order.
        var left: [Date: [ProgramDay]] = [:]
        var found: [Reminder] = []
        for offset in 0..<Self.daysAhead {
            guard let date = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now)),
                let at = time(on: date, calendar: calendar), at > now, offset > 0 || !trainedToday
            else { continue }
            if let comeback, date >= comeback.from { break }
            let trains = trains(on: date, calendar: calendar)
            guard let program = [waiting, program].compactMap(\.self).first(where: { $0.calendar.isInProgram(date) })
            else {
                if trains { found.append(Reminder(at: at, day: nil)) }
                continue
            }
            let week = program.calendar.week(of: date)
            if ProgramCalendar.runsOnAnyDays(program.days) {
                let start = program.calendar.firstDate(week: week)
                var days = left[start] ?? program.toDo(week: week)
                if trains, !days.isEmpty { found.append(Reminder(at: at, day: days.removeFirst().name)) }
                left[start] = days
            } else if let day = setDay(on: date, week: week, in: program, calendar: calendar) {
                found.append(Reminder(at: at, day: day.name))
            }
        }
        let back = comeback?.reminder(for: self, now: now, calendar: calendar)
        return found + [back].compactMap(\.self)
    }

    /// The program day that runs on a date, as its week changed it; nil when it rests or is done.
    private func setDay(on date: Date, week: Int, in program: Running, calendar: Calendar) -> ProgramDay? {
        let toDo = program.toDo(week: week)
        let changes = program.changes.filter { $0.week == week }
        let moved = changes.first { change in
            guard case .moved(let to) = change.kind else { return false }
            return calendar.isDate(to, inSameDayAs: date)
        }
        if let moved, let day = toDo.first(where: { $0.dayKey == moved.dayKey }) { return day }
        let weekday = program.calendar.weekday(of: date)
        guard let day = toDo.first(where: { $0.weekday == weekday }) else { return nil }
        let change = changes.first { $0.dayKey == day.dayKey }
        return change == nil || change?.kind == .changed ? day : nil
    }

    /// When that day's reminder comes.
    func time(on date: Date, calendar: Calendar) -> Date? {
        let isWeekend = [Weekday.sat, .sun].contains(Self.weekday(of: date, calendar: calendar))
        let minutes = isWeekend ? weekendMinutes ?? minutes : minutes
        return calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: date)
    }

    private func trains(on date: Date, calendar: Calendar) -> Bool {
        trainingDays.contains(Self.weekday(of: date, calendar: calendar))
    }

    static func weekday(of date: Date, calendar: Calendar) -> Weekday {
        // Calendar weekdays run Sunday = 1 to Saturday = 7.
        Weekday.allCases[(calendar.component(.weekday, from: date) + 5) % 7]
    }
}

extension ProgramBook {
    /// The program with its changed weeks and recent workouts, as far ahead as reminders look.
    public func running(_ program: Program, now: Date) -> WorkoutReminderPlan.Running? {
        guard let days = program.current?.plan.days, let calendar = program.calendar else { return nil }
        // Two weeks reach back past the start of any program week.
        let span = DateInterval(start: now.addingTimeInterval(-14 * 86_400), end: now)
        let recent = (Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: span)) } ?? []).map {
            LoggedDay($0)
        }
        let ahead = now.addingTimeInterval(Double(WorkoutReminderPlan.daysAhead) * 86_400)
        return WorkoutReminderPlan.Running(
            days: days, calendar: calendar, changes: datedChanges(in: program, from: now, to: ahead),
            log: ProgramLog(programID: program.id, logged: recent))
    }
}
