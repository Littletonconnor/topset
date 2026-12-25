import Contracts
import Foundation
import Store

/// What leads Home today, worked out from the active program and this week's
/// workouts. Each case has its own card, so Home is useful with no program,
/// before a program starts, on a rest day and after the workout.
enum HomeToday: Equatable {
    /// No active program: point at the two ways to get one.
    case noProgram
    /// No active program, and workouts behind the lifter: the one trained
    /// longest ago is the next to do again.
    case again(NextAgain)
    /// Back after two weeks away: the program goes on from the week it was
    /// left in, with `day` today, easier than usual.
    case back(Layoff, day: ProgramDay)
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
    /// Today's day became a rest day or moved to another date this week,
    /// by the lifter or their AI.
    case off(day: ProgramDay, change: DatedChange, next: Next?)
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
        resolve(program: program, calendar: calendar, log: log, at: Moment(now: now))
    }

    /// - Parameters:
    ///   - log: finished workouts from at least this program week.
    ///   - moment: now, and the program's dated changes from this week on.
    static func resolve(
        program: ProgramSpec?,
        calendar: ProgramCalendar?,
        log: ProgramLog,
        at moment: Moment
    ) -> HomeToday {
        let now = moment.now
        guard let program, let calendar else { return moment.again.map(HomeToday.again) ?? .noProgram }
        if let layoff = moment.layoff, let day = ProgramCalendar.comeback(program.days, on: now) {
            return .back(layoff, day: day)
        }
        if ProgramCalendar.runsOnAnyDays(program.days) {
            return anyDays(program: program, calendar: calendar, log: log, now: now)
        }
        let days = program.days.filter { $0.weekday != nil }
        if !calendar.hasStarted(now: now) {
            guard let first = calendar.firstSession(in: days) else { return .noProgram }
            return .startsLater(day: first.day, on: first.date)
        }
        guard calendar.week(of: now) <= calendar.weeks else { return .ended(name: program.name) }
        return setDays(days, calendar: calendar, log: log, at: moment)
    }

    /// A program on set weekdays, once it is running: today's day, a day
    /// moved to today, today taken off, or a rest day.
    private static func setDays(_ days: [ProgramDay], calendar: ProgramCalendar, log: ProgramLog, at moment: Moment)
        -> HomeToday
    {
        let now = moment.now
        let week = calendar.week(of: now)
        let done = calendar.done(week: week, days: days, log: log)
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: now) ?? now
        let next = upNext(days, calendar: calendar, log: log, at: Moment(now: tomorrow, changes: moment.changes))
        let today = calendar.startOfDay(now)
        let thisWeek = moment.changes.filter { $0.week == week }
        // A day moved to today runs today, in place of whatever was planned.
        if let moved = thisWeek.first(where: { $0.kind == .moved(today) }),
            let day = days.first(where: { $0.dayKey == moved.dayKey })
        {
            if let on = done[day.dayKey] { return .done(name: day.name, on: on, next: next) }
            return .today(day: day, week: calendar.currentWeek(now: now))
        }
        let weekday = calendar.weekday(of: now)
        if let todays = days.first(where: { $0.weekday == weekday }) {
            // Done earlier this week counts: the day isn't asked for twice.
            if let on = done[todays.dayKey] { return .done(name: todays.name, on: on, next: next) }
            if let change = thisWeek.first(where: { $0.dayKey == todays.dayKey }), change.kind != .changed {
                return .off(day: todays, change: change, next: next)
            }
            return .today(day: todays, week: calendar.currentWeek(now: now))
        }
        // A rest day on which a later day was done early.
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

extension HomeToday {
    /// The day Today's card lists the lifts of: one still to start, or the
    /// next one once today's, or the week's last, is done.
    var lineupDay: ProgramDay? {
        switch self {
        case .done(_, _, let next), .weekDone(_, let next): next?.day
        case .today(let day, _), .upNext(let day, _, _), .startsLater(let day, _), .back(_, let day): day
        case .again(let next): next.day
        default: nil
        }
    }

    /// The workout to come and the day it opens on: now for one to start
    /// today, or for a program that starts early.
    func opens(now: Date) -> Next? {
        switch self {
        case .today(let day, _), .upNext(let day, _, _), .startsLater(let day, _), .back(_, let day):
            Next(day: day, date: now)
        case .done(_, _, let next), .weekDone(_, let next), .rest(let next): next
        case .again(let again): Next(day: again.day, date: now)
        case .off, .noProgram, .ended: nil
        }
    }
}
