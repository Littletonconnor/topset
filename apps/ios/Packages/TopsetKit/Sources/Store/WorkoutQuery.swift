import Foundation
import SwiftData
import Training

/// Reads of finished workouts, for Home, History and the summary.
public enum WorkoutQuery {
    /// Finished workouts, newest first, for @Query in History.
    public static func completed() -> FetchDescriptor<Workout> {
        let status = Workout.Status.completed.rawValue
        return FetchDescriptor<Workout>(
            predicate: #Predicate { $0.statusRaw == status },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )
    }

    /// The workout in progress, for @Query on Home and Programs: at most one row.
    public static func inProgress() -> FetchDescriptor<Workout> {
        let status = Workout.Status.inProgress.rawValue
        var descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate { $0.statusRaw == status },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return descriptor
    }

    /// Finished workouts that started inside an interval, such as one month.
    public static func completed(in interval: DateInterval) -> FetchDescriptor<Workout> {
        let status = Workout.Status.completed.rawValue
        let start = interval.start
        let end = interval.end
        return FetchDescriptor<Workout>(
            predicate: #Predicate { $0.statusRaw == status && $0.startedAt >= start && $0.startedAt < end },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )
    }

    /// The exercises of workouts that started inside an interval, with their
    /// sets loaded in the same read. Fetch it beside `completed(in:)` so
    /// walking those workouts' sets needs no read per exercise.
    public static func exercises(in interval: DateInterval) -> FetchDescriptor<WorkoutExercise> {
        let start = interval.start
        let end = interval.end
        var descriptor = FetchDescriptor<WorkoutExercise>(
            predicate: #Predicate { exercise in
                exercise.workout.flatMap { $0.startedAt >= start && $0.startedAt < end } == true
            }
        )
        descriptor.relationshipKeyPathsForPrefetching = [\.sets]
        return descriptor
    }

    /// Finished workouts on one local day ("2026-12-12"), earliest first, for
    /// History's day sheet.
    public static func completed(onDay localDate: String) -> FetchDescriptor<Workout> {
        let status = Workout.Status.completed.rawValue
        return FetchDescriptor<Workout>(
            predicate: #Predicate { $0.statusRaw == status && $0.localDate == localDate },
            sortBy: [SortDescriptor(\.startedAt)]
        )
    }

    /// Time and working sets for a workout's logged sets.
    public static func figures(of workout: Workout) -> WorkoutFigures {
        // A running workout counts up to now; an imported one with no end time has no length.
        let end = workout.endedAt ?? (workout.status == .inProgress ? .now : workout.startedAt)
        let exercises = workout.exercises.map { exercise in
            WorkoutFigures.Exercise(
                traits: Catalog.exercise(exercise.exerciseID)?.traits
                    ?? ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral),
                sets: exercise.sets.filter(\.isLogged).map(\.input)
            )
        }
        return WorkoutFigures.make(durationSeconds: Int(end.timeIntervalSince(workout.startedAt)), exercises: exercises)
    }
}
