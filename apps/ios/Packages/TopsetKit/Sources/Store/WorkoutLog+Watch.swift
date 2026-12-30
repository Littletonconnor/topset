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

    /// A lift with one set, about to be logged, under the ids the Watch knows them by. It goes after the lifts begun
    /// and fills no slot: another lift may have it by now.
    public func addDone(
        _ exercise: CatalogExercise, ids: (lift: String, set: String), as type: SetType, to workout: Workout
    ) -> WorkoutExercise {
        var order = workout.orderedExercises.filter { !$0.isDeleted }
        let index = order.lastIndex { $0.sets.contains(where: \.isLogged) }.map { $0 + 1 } ?? 0
        let lift = WorkoutExercise(
            exercise: exercise, position: index + 1,
            plan: PrescriptionInput(sets: 1, reps: nil, rpe: nil, target: .rpe),
            targetLoadLb: nil, lastTime: nil)
        lift.id = ids.lift
        lift.workout = workout
        context.insert(lift)
        let set = WorkoutSet(position: 1, row: .init(type: type, loadLb: nil, reps: nil))
        set.id = ids.set
        insertSet(set, into: lift)
        order.insert(lift, at: index)
        tidySupersets(order)
        commit(workout)
        return lift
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
