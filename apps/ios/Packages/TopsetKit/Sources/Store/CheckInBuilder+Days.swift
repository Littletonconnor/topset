import Contracts
import Foundation
import SwiftData
import Training

/// Days trained against days planned, for one week.
extension CheckInBuilder {
    /// One week's days, and the program's up to it.
    struct DayCounts {
        let done: Int
        let planned: Int
        let shortInARow: Int
        let inAll: Int
    }

    /// Days trained in each week up to one, never more than planned. Every
    /// lifting workout counts, on the program or not, as new bests do.
    func daysTrained(plan: ProgramSpec, schedule: ProgramCalendar, through week: Int) -> [Int: Int] {
        let span = DateInterval(start: schedule.firstDate(week: 1), end: schedule.firstDate(week: week + 1))
        var done: [Int: Int] = [:]
        for workout in lifted(in: span) { done[schedule.week(of: workout.startedAt), default: 0] += 1 }
        return done.mapValues { min($0, plan.days.count) }
    }

    /// Days trained against days planned this week, and weeks in a row up to it
    /// that ran short, and the days trained in every week so far.
    func dayCounts(
        plan: ProgramSpec, schedule: ProgramCalendar, through week: Int
    ) -> DayCounts {
        let planned = plan.days.count
        let done = daysTrained(plan: plan, schedule: schedule, through: week)
        var short = 0
        while week - short >= 1, (done[week - short] ?? 0) < planned { short += 1 }
        return DayCounts(
            done: done[week] ?? 0, planned: planned, shortInARow: short, inAll: done.values.reduce(0, +))
    }
}
