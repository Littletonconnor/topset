import Contracts
import Foundation
import SwiftData
import Training

/// The check-in's muscles, ratings, stalls and records, read with the same
/// rules as the block check-in.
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

    /// Stalls this week with the set progression builds back from, and records set this week.
    func addLiftNews(to input: inout CheckInInput, ids: Set<String>, from first: Date, to end: Date) {
        let window = DateInterval(start: first, end: max(first, end))
        let stats = (Diagnostics.attempt { try context.fetch(FetchDescriptor<ExerciseStats>()) } ?? []).filter {
            ids.contains($0.exerciseID)
        }
        .sorted { $0.exerciseID < $1.exerciseID }
        for lift in stats {
            if let stalled = lift.stalledAt, window.contains(stalled), let load = lift.nextLoadLb,
                let reps = lift.nextRepsMin
            {
                input.stalls.append(.init(exerciseId: lift.exerciseID, next: GoalSet(loadLb: load, reps: Int(reps))))
            }
            if let at = lift.bestAt, window.contains(at), let record = recordSet(lift, in: window) {
                input.records.append(record)
            }
        }
    }

    /// The set this week that made the lift's best e1RM.
    private func recordSet(_ stats: ExerciseStats, in window: DateInterval) -> CheckInInput.Record? {
        guard let best = stats.bestE1RMLb, let exercise = Catalog.exercise(stats.exerciseID) else { return nil }
        let id = stats.exerciseID
        let sets = (Diagnostics.attempt { try context.fetch(WorkoutQuery.sets(in: window)) } ?? [])
            .filter { $0.isLogged && $0.type.isWork && $0.exercise?.exerciseID == id }.map(\.input)
        guard let top = E1RM.best(sets, tracking: exercise.tracking, loadingType: exercise.loadingType),
            top.e1rmLb >= best - 0.5, sets.indices.contains(top.setIndex),
            let load = sets[top.setIndex].loadLb, let reps = sets[top.setIndex].reps
        else { return nil }
        return .init(exerciseId: id, loadLb: load, reps: reps)
    }
}
