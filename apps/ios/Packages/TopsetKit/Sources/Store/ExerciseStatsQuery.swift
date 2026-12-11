import Foundation
import SwiftData

/// Reads of the per-exercise figures computed when workouts finish.
public enum ExerciseStatsQuery {
    public static func stats(for exerciseID: String, in context: ModelContext) -> ExerciseStats? {
        var descriptor = FetchDescriptor<ExerciseStats>(predicate: #Predicate { $0.exerciseID == exerciseID })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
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
        let descriptor = FetchDescriptor<WorkoutExercise>(predicate: #Predicate { $0.exerciseID == exerciseID })
        let all = (try? context.fetch(descriptor)) ?? []
        return
            all
            .filter { $0.workout?.status == .completed && ($0.workout?.startedAt ?? .distantFuture) < date }
            .sorted { ($0.workout?.startedAt ?? .distantPast) > ($1.workout?.startedAt ?? .distantPast) }
            .prefix(limit)
            .map { $0 }
    }
}
