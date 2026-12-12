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
    /// Today's day is logged; the next session follows.
    case done(name: String, next: Next?)
    /// Nothing planned today.
    case rest(next: Next?)

    struct Next: Equatable {
        let day: ProgramDay
        let date: Date
    }

    /// - Parameter doneToday: names of workouts finished today.
    static func resolve(
        program: ProgramSpec?,
        calendar: ProgramCalendar?,
        doneToday: [String],
        now: Date
    ) -> HomeToday {
        guard let program, let calendar else { return .noProgram }
        let days = program.days.filter { $0.weekday != nil }
        if !calendar.hasStarted(now: now) {
            let first = days.min { ($0.weekday?.number ?? 8) < ($1.weekday?.number ?? 8) }
            guard let first, let weekday = first.weekday else { return .noProgram }
            return .startsLater(day: first, on: calendar.date(week: 1, weekday: weekday))
        }
        guard calendar.week(of: now) <= calendar.weeks else { return .ended(name: program.name) }
        let weekday = calendar.weekday(of: now)
        let next = next(after: now, days: days, calendar: calendar)
        guard let todays = days.first(where: { $0.weekday == weekday }) else { return .rest(next: next) }
        if doneToday.contains(todays.name) { return .done(name: todays.name, next: next) }
        return .today(day: todays, week: calendar.currentWeek(now: now))
    }

    /// The next planned day after today, within the program.
    static func next(after now: Date, days: [ProgramDay], calendar: ProgramCalendar) -> Next? {
        for offset in 1...7 {
            guard let date = Calendar.current.date(byAdding: .day, value: offset, to: now),
                calendar.week(of: date) <= calendar.weeks
            else { return nil }
            let weekday = calendar.weekday(of: date)
            if let day = days.first(where: { $0.weekday == weekday }) { return Next(day: day, date: date) }
        }
        return nil
    }
}
