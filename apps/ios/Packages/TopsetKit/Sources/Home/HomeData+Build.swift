import Contracts
import Foundation
import Store
import Training

nonisolated extension HomeData {
    /// What the builder reads: the last 12 weeks of workouts and the active program.
    struct Inputs {
        var workouts: [Workout]
        var totalWorkouts: Int
        /// How many of them were logged in Topset.
        var loggedHere = 0
        var program: Store.Program?
    }

    init(_ inputs: Inputs, now: Date) {
        self.now = now
        workouts = inputs.totalWorkouts
        loggedHere = inputs.loggedHere
        liftedOn = Set(inputs.workouts.map(\.localDate))
        cardioOnly = liftedOn.subtracting(inputs.workouts.lazy.filter(\.hasLift).map(\.localDate))
        guard let source = inputs.program, let plan = source.current?.plan, let calendar = source.calendar else {
            return
        }
        let week = calendar.currentWeek(now: now)
        // A program that starts later plans nothing yet: this week counts sessions alone.
        guard calendar.hasStarted(now: now) else {
            program = Program(week: 0, weeks: calendar.weeks, startsOn: calendar.firstDay)
            return
        }
        program = Program(week: week, weeks: calendar.weeks, isEasy: calendar.isEasy(week: week))
        if ProgramCalendar.runsOnAnyDays(plan.days) {
            let log = ProgramLog(programID: source.id, workouts: inputs.workouts)
            let left =
                Calendar.current.dateComponents(
                    [.day], from: calendar.startOfDay(now), to: calendar.lastDate(week: week)
                ).day ?? 0
            anyDays = AnyDaysWeek(
                done: calendar.done(week: week, days: plan.days, log: log).count, of: plan.days.count,
                daysLeft: max(0, left + 1))
        } else {
            let dates = WeekDays(containing: now).days.map(\.date)
            let planned = source.plannedDates(dates)
            plannedWeekdays = Set(dates.indices.filter { planned.contains(dates[$0]) }.map { $0 + 1 })
        }
    }
}
