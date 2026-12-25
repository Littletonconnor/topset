import Foundation
import SwiftData
import Training

/// What a workout logged on the Apple Watch needs beyond the phone's own taps.
extension WorkoutLog {
    /// One more set like the lift's last, under the id the Watch gave it. A set already there stays as it is.
    @discardableResult
    public func addSet(to exercise: WorkoutExercise, id: String) -> WorkoutSet? {
        guard let workout = exercise.workout else { return nil }
        if let there = exercise.sets.first(where: { $0.id == id }) { return there }
        appendSet(to: exercise)
        guard let added = exercise.orderedSets.last else { return nil }
        added.id = id
        commit(workout)
        return added
    }

    /// Moves a set just logged to when the Watch logged it, which is earlier
    /// when the phone was out of reach. Its rest ran from then too.
    public func backdate(_ set: WorkoutSet, to date: Date, resting: Bool) {
        guard set.isLogged, let workout = set.exercise?.workout else { return }
        set.completedAt = date
        if resting, workout.restEndsAt != nil {
            workout.restEndsAt = date.addingTimeInterval(TimeInterval(workout.restTotalSeconds))
        }
        commit(workout)
    }

    /// Marks when the set was last changed on the Watch, so a later change on
    /// the phone wins over an earlier one there that arrives afterwards.
    public func stamp(_ set: WorkoutSet, at date: Date) {
        set.updatedAt = date
        save()
    }

    /// Replaces the workout's entry in Apple Health with the Watch's.
    public func replaceHealthWorkout(_ workout: Workout, with id: UUID) {
        workout.healthWorkoutID = id.uuidString
        commit(workout)
    }
}
