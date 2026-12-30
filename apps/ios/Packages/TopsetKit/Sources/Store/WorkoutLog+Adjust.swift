import Contracts
import Foundation
import SwiftData
import Training

/// A change to today's session while it runs. Sets already logged never
/// change: they are what was done. Only the sets left take the new weight,
/// count or lift.
extension WorkoutLog {
    public func apply(_ changes: [AdjustOp], to workout: Workout) {
        for change in changes {
            let targets = workout.orderedExercises.filter { exercise in
                change.slotKey.map { $0 == exercise.slotKey } ?? (exercise.slotKey != nil)
            }
            for exercise in targets { apply(change, to: exercise) }
        }
        commit(workout)
    }

    func apply(_ change: AdjustOp, to exercise: WorkoutExercise) {
        let left = exercise.orderedSets.filter { !$0.isLogged && $0.type.isWork }
        let catalog = Catalog.exercise(exercise.exerciseID)
        let loading = catalog?.loadingType ?? .barbell
        let gym = gymInput.forLift(catalog)
        switch change {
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
        let working = exercise.sets.count(where: { $0.type.isWork })
        let removable = min(-delta, left.count, max(working - 1, 0))
        for set in left.suffix(removable) { context.delete(set) }
        exercise.plannedSets = max(1, exercise.plannedSets - removable)
    }
}
