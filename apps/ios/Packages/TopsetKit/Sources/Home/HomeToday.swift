import Contracts
import Foundation
import Store

/// What leads Home today, worked out from the active program and this week's
/// workouts. Each case has its own card, so Home is useful with no program,
/// before a program starts, on a rest day and after the workout.
enum HomeToday: Equatable {
    /// No active program: point at the two ways to get one.
    case noProgram
    /// The program's last week has passed: ask for the next block.
    case ended(name: String)
    /// The program begins later: preview its first day.
    case startsLater(day: ProgramDay, on: Date)
    /// Today's day, still to do.
    case today(day: ProgramDay, week: Int)
    /// Today's day is logged, today or earlier in its week; the next session follows.
    case done(name: String, on: Date, next: Next?)
    /// Nothing planned today.
    case rest(next: Next?)
    /// A program on any days: the first day not done this week, any day the
    /// lifter opens the app. `place` of `of`: "Day 3 of 4".
    case upNext(day: ProgramDay, place: Int, of: Int)
    /// A program on any days with every day of this week done; the next week's first day follows.
    case weekDone(count: Int, next: Next?)

    struct Next: Equatable {
        let day: ProgramDay
        let date: Date
    }

    /// - Parameter log: finished workouts from at least this program week.
    static func resolve(
        program: ProgramSpec?,
        calendar: ProgramCalendar?,
        log: ProgramLog,
        now: Date
    ) -> HomeToday {
        guard let program, let calendar else { return .noProgram }
        if ProgramCalendar.runsOnAnyDays(program.days) {
            return anyDays(program: program, calendar: calendar, log: log, now: now)
        }
        let days = program.days.filter { $0.weekday != nil }
        if !calendar.hasStarted(now: now) {
            guard let first = calendar.firstSession(in: days) else { return .noProgram }
            return .startsLater(day: first.day, on: first.date)
        }
        guard calendar.week(of: now) <= calendar.weeks else { return .ended(name: program.name) }
        let done = calendar.done(week: calendar.week(of: now), days: days, log: log)
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: now) ?? now
        let next = calendar.upNext(days, log: log, from: tomorrow).map {
            Next(day: $0.day, date: $0.date)
        }
        let weekday = calendar.weekday(of: now)
        if let todays = days.first(where: { $0.weekday == weekday }) {
            // Done earlier this week counts: the day isn't asked for twice.
            if let on = done[todays.dayKey] { return .done(name: todays.name, on: on, next: next) }
            return .today(day: todays, week: calendar.currentWeek(now: now))
        }
        // A rest day on which a later day was done early.
        let today = calendar.startOfDay(now)
        if let early = days.first(where: { done[$0.dayKey] == today }) {
            return .done(name: early.name, on: today, next: next)
        }
        return .rest(next: next)
    }

    /// Any days: every day offers the next day in order, so none is a rest day
    /// and nothing is missed; once the week's days are in, the card rests.
    private static func anyDays(program: ProgramSpec, calendar: ProgramCalendar, log: ProgramLog, now: Date)
        -> HomeToday
    {
        let days = program.days
        if !calendar.hasStarted(now: now) {
            guard let first = calendar.firstSession(in: days) else { return .noProgram }
            return .startsLater(day: first.day, on: first.date)
        }
        let week = calendar.week(of: now)
        guard week <= calendar.weeks else { return .ended(name: program.name) }
        let done = calendar.done(week: week, days: days, log: log)
        let today = calendar.startOfDay(now)
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: now) ?? now
        let later = calendar.upNext(days, log: log, from: tomorrow).map { Next(day: $0.day, date: $0.date) }
        guard let next = days.first(where: { done[$0.dayKey] == nil }) else {
            return .weekDone(count: days.count, next: later)
        }
        if let trained = days.first(where: { done[$0.dayKey] == today }) {
            return .done(name: trained.name, on: today, next: later)
        }
        return .upNext(day: next, place: ProgramCalendar.position(of: next, in: days), of: days.count)
    }
}
