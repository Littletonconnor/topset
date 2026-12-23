import Foundation
import SwiftData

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

    /// Records the workout's id in Apple Health, so it is written once and the
    /// server knows the two are the same workout.
    public func recordHealthWorkout(_ workout: Workout, id: UUID) {
        guard workout.healthWorkoutID == nil else { return }
        workout.healthWorkoutID = id.uuidString
        commit(workout)
    }
}
