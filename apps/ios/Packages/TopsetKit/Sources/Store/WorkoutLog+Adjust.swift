import Contracts
import Foundation
import SwiftData
import Training

/// A change to today's session while it runs. Sets already logged never
/// change: they are what was done. Only the sets left take the new weight,
/// count or lift.
extension WorkoutLog {
    /// - Parameter planned: the lift each slot runs this week. A weight named for it stays off one the lifter
    ///   swapped in.
    /// - Parameter slots: only the lifts in these slots change, ones the workout got back after the rest had
    ///   changed; nil for all of them.
    public func apply(
        _ changes: [AdjustOp], to workout: Workout, planned: [String: String] = [:], slots: Set<String>? = nil
    ) {
        let opening = slots == nil ? !Self.hasWorkingSet(in: workout) : workout.deload
        var planned = planned
        var moved: Set<String> = []
        for change in changes {
            if case .swapExercise(let slotKey, let exerciseID) = change { planned[slotKey] = exerciseID }
            let targets = workout.orderedExercises.filter { exercise in
                guard !exercise.isDeleted, let own = exercise.slotKey, slots?.contains(own) ?? true else {
                    return false
                }
                return change.slotKey.map { $0 == own } ?? true
            }
            for exercise in targets {
                if case .setLoad(let slotKey, _) = change,
                    planned[slotKey, default: exercise.exerciseID] != exercise.exerciseID
                {
                    continue
                }
                let before = exercise.nextWorkLb
                apply(change, to: exercise)
                if change.isLoad, exercise.nextWorkLb != before { moved.insert(exercise.id) }
            }
        }
        for exercise in workout.orderedExercises where moved.contains(exercise.id) { follow(exercise) }
        // Nothing lifted yet: the whole workout is the lighter one it would have opened as.
        if opening, changes.contains(where: SessionPlan.lighterDay) {
            workout.deload = true
            for exercise in workout.orderedExercises {
                guard let own = exercise.slotKey, slots?.contains(own) ?? true else { continue }
                exercise.easeEffort()
            }
        }
        commit(workout)
    }

    /// Brings the rest of a lift in line with its new weight: the warm-ups to come climb to it, and it no longer
    /// says why the old one was picked.
    private func follow(_ exercise: WorkoutExercise) {
        exercise.targetReason = nil
        exercise.percent = nil
        exercise.maxLb = nil
        climbAgain(exercise)
    }

    /// The warm-ups still to do, worked out again for the lift's weight now.
    func climbAgain(_ exercise: WorkoutExercise) {
        guard !exercise.sets.contains(where: { $0.isLogged && $0.type.isWork }),
            exercise.sets.contains(where: { !$0.isLogged && $0.type == .warmup })
        else { return }
        removeOpenWarmUps(exercise)
        fillWarmUps(exercise)
    }

    func apply(_ change: AdjustOp, to exercise: WorkoutExercise) {
        // A set an earlier change took away is still listed until the save.
        let left = exercise.orderedSets.filter { !$0.isDeleted && !$0.isLogged && $0.type.isWork }
        let catalog = Catalog.exercise(exercise.exerciseID)
        let loading = catalog?.loadingType ?? .barbell
        let gym = gymInput.forLift(catalog)
        switch change {
        // A lift already done keeps the weight it was done at, which its next one builds on.
        case .scaleLoad where left.isEmpty, .setLoad where left.isEmpty:
            return
        case .scaleLoad(_, let pct):
            for set in left {
                guard let load = set.loadLb else { continue }
                set.loadLb = Loads.snap(load * Double(100 + pct) / 100, loadingType: loading, gym: gym)
                set.plannedLoadLb = set.loadLb
            }
            exercise.targetLoadLb = exercise.targetLoadLb.map {
                Loads.snap($0 * Double(100 + pct) / 100, loadingType: loading, gym: gym)
            }
        case .setLoad(_, let loadLb):
            let own = left.filter { $0.ownReps != nil }
            _ = exercise.shift(own, from: exercise.targetLoadLb, to: loadLb) {
                Loads.snap($0, loadingType: loading, gym: gym)
            }
            for set in left {
                if set.ownReps == nil { set.loadLb = loadLb }
                set.plannedLoadLb = set.loadLb
            }
            exercise.targetLoadLb = loadLb
        case .changeSets(_, let delta):
            changeSets(of: exercise, by: delta, left: left)
        case .swapExercise(_, let exerciseID):
            guard let replacement = Catalog.exercise(exerciseID) else { return }
            swap(exercise, for: replacement, athlete: Profile(context: context).current())
        case .skipExercise, .skipDay:
            skip(exercise)
        case .moveDay, .addFromDay:
            return
        }
    }

    /// More sets copy the last; fewer take away sets left from the end, never
    /// below one set in all.
    private func changeSets(of exercise: WorkoutExercise, by delta: Int, left: [WorkoutSet]) {
        if delta > 0 {
            for _ in 0..<delta { addSet(to: exercise) }
            exercise.plannedSets += delta
            return
        }
        let working = exercise.sets.count(where: { !$0.isDeleted && $0.type.isWork })
        let removable = min(-delta, left.count, max(working - 1, 0))
        for set in left.suffix(removable) { context.delete(set) }
        exercise.plannedSets = max(1, exercise.plannedSets - removable)
    }
}

extension WorkoutExercise {
    /// The weight of its next working set.
    fileprivate var nextWorkLb: Double? {
        orderedSets.first { !$0.isDeleted && !$0.isLogged && $0.type.isWork }?.loadLb
    }

    /// Its effort as a lighter workout asks for it.
    func easeEffort() {
        rpeMin = rpeMin.map { min($0, Prescription.easedRPE) }
        rpeMax = rpeMax.map { min($0, Prescription.easedRPE) }
    }
}

extension AdjustOp {
    var isLoad: Bool {
        switch self {
        case .scaleLoad, .setLoad: true
        case .changeSets, .swapExercise, .skipExercise, .skipDay, .moveDay, .addFromDay: false
        }
    }
}
