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

    /// The first finished workout: at most one row.
    public static func first() -> FetchDescriptor<Workout> {
        var descriptor = completed()
        descriptor.sortBy = [SortDescriptor(\.startedAt, order: .forward)]
        descriptor.fetchLimit = 1
        return descriptor
    }

    /// Finished workouts logged in Topset, leaving out those brought in from another app or Apple Health.
    public static func loggedHere() -> FetchDescriptor<Workout> {
        let status = Workout.Status.completed.rawValue
        return FetchDescriptor<Workout>(
            predicate: #Predicate { $0.statusRaw == status && $0.importID == nil && $0.healthSource == nil }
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

    /// Every set of workouts that started inside an interval, in one read.
    /// Group them by `exercise` rather than walking each exercise's `sets`,
    /// which reads the store once per exercise.
    public static func sets(in interval: DateInterval) -> FetchDescriptor<WorkoutSet> {
        let start = interval.start
        let end = interval.end
        return FetchDescriptor<WorkoutSet>(
            predicate: #Predicate { set in
                set.exercise.flatMap { exercise in
                    exercise.workout.flatMap { $0.startedAt >= start && $0.startedAt < end }
                } == true
            },
            sortBy: [SortDescriptor(\.position)]
        )
    }

    /// Every set ever done of one exercise, in one read.
    public static func sets(of exerciseID: String) -> FetchDescriptor<WorkoutSet> {
        FetchDescriptor<WorkoutSet>(
            predicate: #Predicate { set in set.exercise.flatMap { $0.exerciseID == exerciseID } == true },
            sortBy: [SortDescriptor(\.position)]
        )
    }

    /// Logged sets by the exercise they belong to, in planned order: what
    /// `sets(in:)` and `sets(of:)` read, ready to look up.
    public static func logged(_ sets: [WorkoutSet]) -> [PersistentIdentifier: [WorkoutSet]] {
        var grouped: [PersistentIdentifier: [WorkoutSet]] = [:]
        for set in sets where set.isLogged {
            guard let exercise = set.exercise?.persistentModelID else { continue }
            grouped[exercise, default: []].append(set)
        }
        return grouped
    }

    /// One finished workout, for its sheet in History.
    public static func completed(id: String) -> FetchDescriptor<Workout> {
        let status = Workout.Status.completed.rawValue
        return FetchDescriptor<Workout>(predicate: #Predicate { $0.statusRaw == status && $0.id == id })
    }

    /// Finished workouts on one local day ("2026-12-12"), earliest first.
    public static func completed(onDay localDate: String) -> FetchDescriptor<Workout> {
        let status = Workout.Status.completed.rawValue
        var descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate { $0.statusRaw == status && $0.localDate == localDate },
            sortBy: [SortDescriptor(\.startedAt)]
        )
        // The sheet lists them as it opens; asking for each lift by itself was a read apiece.
        descriptor.relationshipKeyPathsForPrefetching = [\.exercises]
        return descriptor
    }

    /// How many workouts are finished, counted without reading them.
    @MainActor
    public static func count(in context: ModelContext) -> Int {
        do {
            return try context.fetchCount(completed())
        } catch {
            Diagnostics.report(error, area: "workout.count")
            return 0
        }
    }

    /// Time and working sets for a workout's logged sets.
    public static func figures(of workout: Workout) -> WorkoutFigures {
        // A running workout counts up to now; an imported one with no end time has no length.
        let end = workout.endedAt ?? (workout.status == .inProgress ? .now : workout.startedAt)
        let exercises = workout.exercises.map { exercise in
            WorkoutFigures.Exercise(
                traits: Catalog.exercise(exercise.exerciseID)?.traits
                    ?? ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral),
                sets: exercise.sets.filter(\.isLogged).counted
            )
        }
        return WorkoutFigures.make(durationSeconds: Int(end.timeIntervalSince(workout.startedAt)), exercises: exercises)
    }
}
