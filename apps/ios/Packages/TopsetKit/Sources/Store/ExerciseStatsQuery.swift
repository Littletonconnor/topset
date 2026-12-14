import Foundation
import SwiftData

/// Reads of the per-exercise figures computed when workouts finish.
public enum ExerciseStatsQuery {
    public static func stats(for exerciseID: String, in context: ModelContext) -> ExerciseStats? {
        var descriptor = FetchDescriptor<ExerciseStats>(predicate: #Predicate { $0.exerciseID == exerciseID })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    /// The next load each exercise's own history gives, in one fetch: what
    /// a workout pre-fills before a plan's load. Exercises never logged, or
    /// with no load yet, are left out.
    public static func nextLoads(for exerciseIDs: Set<String>, in context: ModelContext) -> [String: Double] {
        let ids = Array(exerciseIDs)
        let descriptor = FetchDescriptor<ExerciseStats>(predicate: #Predicate { ids.contains($0.exerciseID) })
        let stats = (try? context.fetch(descriptor)) ?? []
        return Dictionary(
            stats.compactMap { stat in stat.nextLoadLb.map { (stat.exerciseID, $0) } },
            uniquingKeysWith: { first, _ in first })
    }

    /// The exercises logged most recently, for the picker's Recent section.
    public static func recent(limit: Int = 8) -> FetchDescriptor<ExerciseStats> {
        var descriptor = FetchDescriptor<ExerciseStats>(sortBy: [SortDescriptor(\.lastPerformedAt, order: .reverse)])
        descriptor.fetchLimit = limit
        return descriptor
    }

    /// Logged working sets of an exercise in earlier finished workouts, newest
    /// first: the history the progression rule judges.
    static func exposures(of exerciseID: String, before date: Date, in context: ModelContext, limit: Int = 6)
        -> [WorkoutExercise]
    {
        // Filtered, sorted and cut in the store, so years of history read
        // only the rows asked for.
        let completed = Workout.Status.completed.rawValue
        var descriptor = FetchDescriptor<WorkoutExercise>(
            predicate: #Predicate<WorkoutExercise> { entry in
                entry.exerciseID == exerciseID && (entry.workout?.statusRaw ?? "") == completed
                    && (entry.workout?.startedAt ?? date) < date
            },
            sortBy: [SortDescriptor(\.workout?.startedAt, order: .reverse)])
        if limit < Int.max { descriptor.fetchLimit = limit }
        return (try? context.fetch(descriptor)) ?? []
    }
}
