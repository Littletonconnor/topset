import Foundation
import SwiftData

extension WorkoutLog {
    /// Deletes a set, and returns what Undo needs to put it back.
    @discardableResult
    public func delete(_ set: WorkoutSet) -> DeletedSet? {
        guard let workout = set.exercise?.workout else { return nil }
        let deleted = DeletedSet(set)
        context.delete(set)
        commit(workout)
        return deleted
    }

    /// Puts a deleted set back where it was, with its numbers and check. One
    /// still to do stays out of a workout finished since.
    public func restore(_ deleted: DeletedSet) {
        guard !deleted.exercise.isGone, let workout = deleted.exercise.workout,
            workout.status == .inProgress || deleted.completedAt != nil,
            !deleted.exercise.sets.contains(where: { $0.id == deleted.id })
        else { return }
        insertSet(deleted.remade(), into: deleted.exercise)
        commit(workout)
    }

    /// Takes a lift out of the workout. A superset left with one lift is
    /// no superset, so that lift goes back to being on its own.
    public func remove(_ exercise: WorkoutExercise) {
        guard let workout = exercise.workout else { return }
        let order = workout.orderedExercises.filter { $0.id != exercise.id }
        context.delete(exercise)
        tidySupersets(order)
        commit(workout)
    }
}
