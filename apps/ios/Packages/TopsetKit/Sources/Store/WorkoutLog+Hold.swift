import Contracts
import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// Holds a lift that hurts: the easier lift takes the sets left, a fifth
    /// lighter than usual, and the program uses it too until the lifter says
    /// it's better. With nothing easier the rest of the lift is skipped, and
    /// it comes back lighter next time.
    /// - Returns: the lift that took its place, and the program change to undo.
    @discardableResult
    public func hold(
        _ exercise: WorkoutExercise, _ answer: SoreAnswer, plan: WorkoutPlan?, at date: Date = .now
    ) -> (added: WorkoutExercise?, change: ChangeEntry?) {
        let id = exercise.exerciseID
        let before = SoreLift.find(id, defaults: defaults)
        let days = before == nil ? WayBack.days : WayBack.daysAgain
        var lift = SoreLift(
            id: id, spot: answer.spot, insteadID: answer.easier?.id,
            askAt: date.addingTimeInterval(Double(days) * 86_400))
        lift.times = (before?.times ?? 0) + 1
        // Hurting again on the way back, it still climbs to where it first stopped.
        let first = before.flatMap { $0.isResting(at: date) ? $0.loadLb : nil }
        lift.loadLb = first ?? exercise.sets.filter { $0.type.isWork }.compactMap(\.loadLb).max()
        guard let easier = answer.easier, let instead = Catalog.exercise(easier.id) else {
            lift.backAt = date
            lift.save(defaults, at: date)
            skip(exercise)
            Diagnostics.note("sore lift stopped", area: "workout", ["times": .int(lift.times)])
            return (nil, nil)
        }
        let book = ProgramBook(context: context)
        let change = plan.flatMap { plan in
            book.findProgram(plan.programID).flatMap {
                book.standIn(for: &lift, in: $0, fromWeek: plan.week, at: date)
            }
        }
        lift.save(defaults, at: date)
        let added = swap(exercise, for: instead, athlete: Profile(context: context).current())
        if let added, let workout = added.workout {
            apply(.scaleLoad(slotKey: nil, pct: WayBack.easePct), to: added)
            if let load = added.targetLoadLb {
                added.targetReason = String(localized: "Starting light: \(loadText(load)).")
            }
            commit(workout)
        }
        Diagnostics.note("sore lift swapped", area: "workout", ["times": .int(lift.times)])
        return (added, change)
    }
}
