import Contracts
import Foundation
import SwiftData
import Training

/// The week's muscles, read with the same rules as a program's last week.
extension CheckInBuilder {
    /// The plan's slots as the block rules read them, each with its lift's sessions.
    func reviewSlots(_ read: WeekRead, reviewer: BlockReviewer) -> [ReviewSlot] {
        let chain = reviewer.sameName(as: read.program)
        return read.plan.days.flatMap { day in
            day.prescriptions.compactMap {
                reviewer.reviewSlot($0, day: day, chain: chain, history: read.histories[$0.exerciseID] ?? [])
            }
        }
    }

    /// Each group the plan trains: its weekly sets against its range, and from
    /// week 2 on whether its lifts over the last two weeks say keep, add or remove.
    func muscleLines(_ read: WeekRead, slots: [ReviewSlot], reviewer: BlockReviewer) -> [WeeklyCheckIn.MuscleLine] {
        let since = LocalDate.string(for: read.schedule.firstDate(week: max(1, read.week - 1)))
        let experience = reviewer.lifter()?.experience ?? .intermediate
        let answers = read.week >= 2 ? CheckInSignals.answers(slots, since: since, experience: experience) : [:]
        return PlanVolume.weekly(read.plan.days) { Catalog.exercise($0)?.input }.compactMap { row in
            guard let band = PeriodVolume.groupTargets[row.group] else { return nil }
            return WeeklyCheckIn.MuscleLine(
                group: row.group, sets: row.sets, band: band, answer: answers[row.group] ?? .keep)
        }
    }
}
