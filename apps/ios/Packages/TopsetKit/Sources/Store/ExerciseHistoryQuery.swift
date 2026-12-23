import Foundation
import SwiftData
import Training

/// Reads one exercise's history for the Exercise screen.
public enum ExerciseHistoryQuery {
    /// Every finished workout's sets of an exercise. Runs on a context of its
    /// own, off the main actor, so the screen draws at once and fills in.
    @concurrent
    public static func load(_ exerciseID: String, from container: ModelContainer) async -> ExerciseHistory {
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<WorkoutExercise>(predicate: #Predicate { $0.exerciseID == exerciseID })
        let rows = Diagnostics.attempt { try context.fetch(descriptor) } ?? []
        let exercise = Catalog.exercise(exerciseID)
        let traits =
            exercise?.traits
            ?? ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
        let workouts: [(id: String, date: Date, sets: [SetInput])] = rows.compactMap { row in
            guard let workout = row.workout, workout.status == .completed else { return nil }
            let sets = row.orderedSets.filter(\.isLogged).map(\.input)
            return sets.isEmpty ? nil : (workout.id, workout.startedAt, sets)
        }
        return ExerciseHistory(
            workouts, traits: traits, scale: exercise?.scale ?? .short, bodyweightLb: BodyQuery.bodyweight(in: context))
    }
}
