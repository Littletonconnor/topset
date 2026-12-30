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

    /// Throws away a workout. One already sent to the server is deleted there too.
    public func discard(_ workout: Workout) {
        workout.status = .discarded
        workout.restEndsAt = nil
        Outbox.enqueue(.deleteSession, recordID: workout.id, in: context)
        routes.remove(workoutID: workout.id, defaults: defaults)
        UnstartedLifts.forget(workout.id, in: defaults)
        context.delete(workout)
        save()
        followStillRunning(from: nil)
    }

    /// Deletes a finished workout from History. Returns its lifts, whose
    /// figures still count it until `refigure(_:)`.
    @discardableResult
    public func delete(_ workout: Workout) -> Set<String> {
        let lifts = Set(workout.exercises.map(\.exerciseID))
        // Its recording is still in Apple Health, and stays there.
        if let run = RunQuery.run(workout.id, in: context), let seconds = run.seconds {
            SettledCardio.add(run.startedAt, seconds: seconds)
        }
        discard(workout)
        return lifts
    }
}
