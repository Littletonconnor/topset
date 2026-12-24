import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// Finished workouts not yet written to Apple Health, oldest first, that
    /// started on or after `since`.
    public func workoutsAwaitingHealth(since: Date) -> [Workout] {
        let completed = Workout.Status.completed.rawValue
        let descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate { $0.statusRaw == completed && $0.healthWorkoutID == nil && $0.startedAt >= since },
            sortBy: [SortDescriptor(\.startedAt)]
        )
        return Diagnostics.attempt { try context.fetch(descriptor) } ?? []
    }

    /// When the lifter was lifting with Topset since `since`, a workout still
    /// going included. Workouts of only cardio are left out.
    public func liftingTimes(since: Date, now: Date) -> [DateInterval] {
        let discarded = Workout.Status.discarded.rawValue
        let descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate { $0.statusRaw != discarded && $0.healthSource == nil && $0.startedAt >= since })
        return (Diagnostics.attempt { try context.fetch(descriptor) } ?? [])
            .filter { workout in workout.exercises.contains { !CardioExercises.isCardio($0.exerciseID) } }
            .map { DateInterval(start: $0.startedAt, end: max($0.startedAt, $0.endedAt ?? now)) }
    }

    /// Records the workout's id in Apple Health, so it is written once and the
    /// server knows the two are the same workout.
    public func recordHealthWorkout(_ workout: Workout, id: UUID) {
        guard workout.healthWorkoutID == nil else { return }
        workout.healthWorkoutID = id.uuidString
        commit(workout)
    }
}
