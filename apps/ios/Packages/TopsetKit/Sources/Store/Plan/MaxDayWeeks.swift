import Contracts
import Foundation
import Training

/// Where a max day's lifts fall in a program: which days have them, which of a
/// week's workouts is heavy, and what each one does.
struct MaxDayWeeks {
    let run: MaxDayRun
    let days: [ProgramDay]
    let calendar: ProgramCalendar

    /// When a day falls in a program week. Days with no weekday are spread over it.
    func date(of day: ProgramDay, week: Int) -> Date {
        if let weekday = day.weekday { return calendar.date(week: week, weekday: weekday) }
        let index = days.firstIndex { $0.dayKey == day.dayKey } ?? 0
        let first = calendar.firstDate(week: week)
        return Calendar.current.date(byAdding: .day, value: index * 7 / max(days.count, 1), to: first) ?? first
    }

    /// The days a lift is on: the program's own, else the one that trains the same movement, else the first.
    func hosts(_ exerciseID: String) -> [ProgramDay] {
        let own = days.filter { day in day.prescriptions.contains { $0.exerciseID == exerciseID } }
        guard own.isEmpty else { return own }
        let pattern = Catalog.exercise(exerciseID)?.movementPattern
        let alike = days.first { day in
            day.prescriptions.contains { Catalog.exercise($0.exerciseID)?.movementPattern == pattern }
        }
        return [alike ?? days.first].compactMap(\.self)
    }

    /// What a lift does on a day of a program week; nil on a day without it, or outside the build-up.
    func dose(_ lift: MaxDayRun.Lift, on day: ProgramDay, week: Int) -> MaxDay.Dose? {
        let date = date(of: day, week: week)
        guard let stretch = run.week(on: date) else { return nil }
        let hosts = hosts(lift.exerciseID)
        guard hosts.contains(where: { $0.dayKey == day.dayKey }) else { return nil }
        let out = run.daysOut(on: date)
        // A week of the build-up can start in the middle of the program's.
        let all = (week - 1...week + 1).flatMap { near in hosts.map { self.date(of: $0, week: near) } }
            .filter { run.week(on: $0) == stretch }.map { run.daysOut(on: $0) }
        return MaxDay.heavyDay(lift.kind, in: all) == out ? MaxDay.heavy(week: stretch) : MaxDay.light(week: stretch)
    }

    /// The first workout of the build-up, from its first day on.
    var firstWorkout: Date? {
        let from = calendar.week(of: run.firstDate)
        return (from...from + 2).flatMap { week in
            days.filter { day in run.lifts.contains { dose($0, on: day, week: week) != nil } }
                .map { date(of: $0, week: week) }
        }.min()
    }
}
