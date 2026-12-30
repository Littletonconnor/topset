import Contracts
import Foundation
import SwiftData
import Training

/// A change to today undone while the workout runs. Sets already logged stay as they were done; the sets left go
/// back to what the day plans without the change. A weight the lifter typed, or one that moved with how a set
/// felt, is theirs and stays.
extension WorkoutLog {
    /// - Parameters:
    ///   - session: the day as it is planned now, without the changes.
    ///   - slots: only the lifts in these slots go back; nil for all of them.
    func takeBack(
        _ changes: [AdjustOp], from workout: Workout, session: SessionPlan, slots: Set<String>? = nil
    ) {
        for slot in session.slots {
            let key = slot.prescription.slotKey
            let own = changes.filter { $0.touches(key) }
            guard !own.isEmpty, slots?.contains(key) ?? true else { continue }
            if let lift = Self.lift(in: key, of: workout) {
                takeBack(own, from: lift, slot: slot, isLighter: session.deload)
            } else if own.contains(where: \.skips) {
                bringBack(slot, to: workout, session: session)
            }
        }
        // Once a set is done at the lighter weights, it was a lighter day.
        if changes.contains(where: SessionPlan.lighterDay), !session.deload, !Self.hasWorkingSet(in: workout) {
            workout.deload = false
        }
        commit(workout)
    }

    /// The lift filling a slot now.
    static func lift(in slotKey: String, of workout: Workout) -> WorkoutExercise? {
        workout.orderedExercises.first { !$0.isDeleted && $0.slotKey == slotKey }
    }

    private func takeBack(
        _ changes: [AdjustOp], from lift: WorkoutExercise, slot: SessionPlan.Slot, isLighter: Bool
    ) {
        let delta = changes.reduce(0) { $0 + $1.setsDelta }
        let isPlanned = lift.exerciseID == slot.prescription.exerciseID
        if !isPlanned, changes.contains(where: { $0.swapsIn(lift.exerciseID) }) {
            swapBack(lift, to: slot, delta: delta)
            return
        }
        let last = lift.work.last
        let ownsWeight = last?.loadLb != last?.plannedLoadLb
        let added = giveBackSets(
            lift, delta: delta, planned: slot.prescription.sets, skipped: changes.contains(where: \.skips))
        guard isPlanned else {
            unscale(lift, by: changes)
            return
        }
        if changes.contains(where: \.isLoad) || !added.isEmpty {
            toPlannedLoads(lift, slot: slot, leaving: ownsWeight ? added : [])
        }
        if !isLighter, changes.contains(where: SessionPlan.lighterDay) {
            lift.rpeMin = slot.prescription.rpe?.min
            lift.rpeMax = slot.prescription.rpe?.max
        }
    }

    /// Gives the lift the sets a change took, never past the plan's, or takes the ones it added that are still to
    /// do. Returns the ids of the sets it got.
    private func giveBackSets(_ lift: WorkoutExercise, delta: Int, planned: Int, skipped: Bool) -> Set<String> {
        let work = lift.work
        guard delta <= 0 || skipped else {
            let left = work.filter { !$0.isLogged }
            let gone = max(0, min(delta, left.count, work.count - 1))
            for set in left.suffix(gone) { context.delete(set) }
            lift.plannedSets = max(1, lift.plannedSets - gone)
            return []
        }
        let missing = max(0, planned - work.count)
        let count = skipped ? missing : min(-delta, missing)
        for _ in 0..<count { appendSet(to: lift) }
        lift.plannedSets += count
        return Set(lift.work.suffix(count).map(\.id))
    }

    /// The sets left take the weights the day plans for them, and the lift says why again.
    /// - Parameters:
    ///   - leaving: sets that keep the weight they have.
    ///   - only: the sets to move; nil for all that are left.
    func toPlannedLoads(
        _ lift: WorkoutExercise, slot: SessionPlan.Slot, leaving: Set<String> = [], only: Set<String>? = nil
    ) {
        guard let workout = lift.workout, let exercise = Catalog.exercise(lift.exerciseID) else { return }
        let work = lift.work
        guard work.contains(where: { !$0.isLogged }) else { return }
        let plan = planned(exercise, slot: slot, on: workout.startedAt)
        for (index, set) in work.enumerated() where !set.isLogged && set.loadLb == set.plannedLoadLb {
            guard !leaving.contains(set.id), only?.contains(set.id) ?? true, !plan.sets.isEmpty else { continue }
            set.loadLb = plan.sets[min(index, plan.sets.count - 1)].loadLb
            set.plannedLoadLb = set.loadLb
        }
        lift.targetLoadLb = plan.lift.targetLoadLb
        lift.targetReason = plan.lift.targetReason
        lift.percent = plan.lift.percent
        lift.maxLb = plan.lift.maxLb
        climbAgain(lift)
    }

    /// A lift the lifter swapped in themselves has no planned weight to go back to: its percent comes off again.
    private func unscale(_ lift: WorkoutExercise, by changes: [AdjustOp]) {
        let share = changes.reduce(1.0) { $0 * $1.loadShare }
        guard share != 1 else { return }
        let catalog = Catalog.exercise(lift.exerciseID)
        let gym = gymInput.forLift(catalog)
        let back = { (load: Double) in Loads.snap(load / share, loadingType: catalog?.loadingType ?? .barbell, gym: gym)
        }
        let left = lift.work.filter { !$0.isLogged }
        guard !left.isEmpty else { return }
        for set in left where set.loadLb == set.plannedLoadLb {
            set.loadLb = set.loadLb.map(back)
            set.plannedLoadLb = set.loadLb
        }
        lift.targetLoadLb = lift.targetLoadLb.map(back)
        climbAgain(lift)
    }
}

extension AdjustOp {
    /// Whether a workout under way feels it in this slot. A day moved, or a lift from another day, waits for Start.
    func touches(_ slot: String) -> Bool {
        switch self {
        case .moveDay, .addFromDay: false
        default: slotKey == nil || slotKey == slot
        }
    }

    var skips: Bool {
        switch self {
        case .skipExercise, .skipDay: true
        default: false
        }
    }

    var setsDelta: Int { if case .changeSets(_, let delta) = self { delta } else { 0 } }

    fileprivate var loadShare: Double {
        if case .scaleLoad(_, let pct) = self { Double(100 + pct) / 100 } else { 1 }
    }

    fileprivate func swapsIn(_ exercise: String) -> Bool {
        if case .swapExercise(_, let exerciseID) = self { exerciseID == exercise } else { false }
    }
}

extension WorkoutExercise {
    /// Its sets that aren't warm-ups, in order, without ones deleted and not yet saved.
    var work: [WorkoutSet] { orderedSets.filter { !$0.isDeleted && $0.type.isWork } }
}
