import Contracts
import Foundation
import SwiftData
import Training

/// When a week is ready to look back on: once its last planned workout is
/// done, or on the evening it ends when one was missed.
extension CheckInBuilder {
    /// The hour a week's last day is late enough to count as over.
    static let readyHour = 18

    /// The program running now, or in the week after its last; nil otherwise.
    func running(at date: Date) -> Program? {
        guard let program = BlockReviewer(context: context).activeProgram(), let schedule = program.calendar,
            schedule.hasStarted(now: date), schedule.week(of: date) <= schedule.weeks + 1
        else { return nil }
        return program
    }

    /// The newest week of a program that is ready to look back on; 0 before the first.
    public func newestDone(of program: Program, at date: Date = .now, calendar: Calendar = .current) -> Int {
        let over = Self.weeks(of: program, at: date).first ?? 0
        guard program.status == .active, let schedule = program.calendar, schedule.isInProgram(date) else {
            return over
        }
        let week = schedule.week(of: date)
        guard week > over else { return over }
        return isDone(week, of: program, at: date, calendar: calendar) ? week : over
    }

    private func isDone(_ week: Int, of program: Program, at date: Date, calendar: Calendar) -> Bool {
        guard let planned = program.current?.plan.days.count, planned > 0, let schedule = program.calendar
        else { return false }
        if Self.isEvening(date, of: schedule.lastDate(week: week), calendar: calendar) { return true }
        let span = DateInterval(start: schedule.firstDate(week: week), end: schedule.firstDate(week: week + 1))
        return lifted(in: span).count >= planned
    }

    /// The lifting workouts finished in a span, newest first.
    func lifted(in span: DateInterval) -> [Workout] {
        (Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: span)) } ?? []).filter(\.hasLift)
    }

    /// True from 6 PM on a week's last day.
    static func isEvening(_ date: Date, of lastDay: Date, calendar: Calendar) -> Bool {
        evening(of: lastDay, calendar: calendar).map { date >= $0 } ?? false
    }

    /// 6 PM on a day.
    static func evening(of day: Date, calendar: Calendar = .current) -> Date? {
        calendar.date(bySettingHour: readyHour, minute: 0, second: 0, of: day)
    }
}

extension CheckInBuilder {
    /// The newest week ready to look back on, opened before or not, worked out off the main actor.
    @concurrent
    public static func latest(in container: ModelContainer, at date: Date) async -> WeeklyCheckIn? {
        CheckInBuilder(context: ModelContext(container)).latest(at: date)
    }

    /// The running program's newest finished week, or the last calendar week with no program.
    public func latest(at date: Date = .now, calendar: Calendar = .current) -> WeeklyCheckIn? {
        guard let program = running(at: date) else {
            return looseSpan(at: date).flatMap { looseWeek($0, askedAt: date) }
        }
        let week = newestDone(of: program, at: date, calendar: calendar)
        // An easy week after a break has nothing to judge.
        guard week >= 1, program.calendar?.isEasy(week: week) != true else { return nil }
        return checkIn(for: program, week: week, at: date, calendar: calendar)
    }

    /// The newest finished week has been opened, told from its dates before anything of it is read.
    func isNewestOpened(at date: Date, calendar: Calendar) -> Bool {
        guard let program = running(at: date) else {
            return looseSpan(at: date).map { opened("").contains(Self.looseID($0)) } ?? false
        }
        return opened(program.id).contains(newestDone(of: program, at: date, calendar: calendar))
    }

    /// The week a workout just finished has made ready, before the lifter has opened it.
    func hasJustEnded(at date: Date) -> Bool {
        guard let program = running(at: date), let schedule = program.calendar, schedule.isInProgram(date)
        else { return false }
        let week = schedule.week(of: date)
        return !schedule.isEasy(week: week) && !opened(program.id).contains(week)
            && newestDone(of: program, at: date) == week
    }

    /// The week under way and the evening it ends, for its notification, worked out off the main actor.
    @concurrent
    static func ending(in container: ModelContainer, at date: Date) async -> (week: WeeklyCheckIn, at: Date)? {
        CheckInBuilder(context: ModelContext(container)).ending(at: date)
    }

    /// Nil once that evening has passed, for a week already opened, and with nothing lifted in it yet.
    func ending(at date: Date) -> (week: WeeklyCheckIn, at: Date)? {
        guard let week = underWay(at: date), let evening = Self.evening(of: week.lastDay), evening > date,
            week.daysDone > 0, !opened(week.programID).contains(week.week)
        else { return nil }
        return (week, evening)
    }

    private func underWay(at date: Date) -> WeeklyCheckIn? {
        guard let program = running(at: date), let schedule = program.calendar, schedule.isInProgram(date) else {
            return Calendar.iso.dateInterval(of: .weekOfYear, for: date).flatMap { looseWeek($0) }
        }
        let week = schedule.week(of: date)
        return schedule.isEasy(week: week) ? nil : checkIn(for: program, week: week, at: date)
    }
}
