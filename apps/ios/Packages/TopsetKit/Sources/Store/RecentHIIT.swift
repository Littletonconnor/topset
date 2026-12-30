import Foundation
import SwiftData

/// The moves of the lifter's own HIIT workouts, as they did them last.
public enum RecentHIIT {
    /// How many of the last HIIT workouts are read.
    private static let workouts = 20

    /// Each move once, newest first, with its weight, its time or reps and its note.
    public static func moves(in context: ModelContext) -> [HIITMove] {
        var seen: Set<String> = []
        return lifts(in: context).filter { seen.insert($0.exerciseID).inserted }.compactMap(HIITMove.init)
    }

    /// The move as it was done last; nil before the first time.
    static func last(of exerciseID: String, in context: ModelContext) -> HIITMove? {
        moves(in: context).first { $0.exerciseID == exerciseID }
    }

    private static func lifts(in context: ModelContext) -> [WorkoutExercise] {
        let completed = Workout.Status.completed.rawValue
        var descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate<Workout> { workout in
                workout.statusRaw == completed && workout.exercises.contains { $0.circuitRestSeconds != nil }
            },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)])
        descriptor.fetchLimit = workouts
        let found = Diagnostics.attempt { try context.fetch(descriptor) } ?? []
        return found.flatMap { $0.orderedExercises.filter(\.isCircuit) }
    }
}
