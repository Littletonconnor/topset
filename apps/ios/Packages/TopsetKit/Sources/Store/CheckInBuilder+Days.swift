import Contracts
import Foundation
import SwiftData
import Training

/// Days trained against days planned, for one week.
extension CheckInBuilder {
    /// Days trained in each week up to one, never more than planned. Every
    /// lifting workout counts, on the program or not, as new bests do.
    func daysTrained(plan: ProgramSpec, schedule: ProgramCalendar, through week: Int) -> [Int: Int] {
        let span = DateInterval(start: schedule.firstDate(week: 1), end: schedule.firstDate(week: week + 1))
        let workouts = (Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: span)) } ?? [])
            .filter { workout in workout.exercises.contains { !CardioExercises.isCardio($0.exerciseID) } }
        var done: [Int: Int] = [:]
        for workout in workouts { done[schedule.week(of: workout.startedAt), default: 0] += 1 }
        return done.mapValues { min($0, plan.days.count) }
    }

    /// Days trained against days planned this week, and weeks in a row up to it
    /// that ran short.
    func dayCounts(
        plan: ProgramSpec, schedule: ProgramCalendar, through week: Int
    ) -> (done: Int, planned: Int, shortInARow: Int) {
        let planned = plan.days.count
        let done = daysTrained(plan: plan, schedule: schedule, through: week)
        var short = 0
        while week - short >= 1, (done[week - short] ?? 0) < planned { short += 1 }
        return (done[week] ?? 0, planned, short)
    }
}
