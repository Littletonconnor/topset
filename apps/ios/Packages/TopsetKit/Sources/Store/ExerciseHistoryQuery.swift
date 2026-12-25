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
        // Three reads however long the history is: walking each row's workout and sets reads the store twice a session.
        var descriptor = FetchDescriptor<WorkoutExercise>(predicate: #Predicate { $0.exerciseID == exerciseID })
        descriptor.relationshipKeyPathsForPrefetching = [\.workout]
        let rows = Diagnostics.attempt { try context.fetch(descriptor) } ?? []
        let logged = WorkoutQuery.logged(
            Diagnostics.attempt { try context.fetch(WorkoutQuery.sets(of: exerciseID)) } ?? [])
        let exercise = Catalog.exercise(exerciseID)
        let traits =
            exercise?.traits
            ?? ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
        let workouts: [(id: String, date: Date, sets: [SetInput])] = rows.compactMap { row in
            guard let workout = row.workout, workout.status == .completed else { return nil }
            let sets = (logged[row.persistentModelID] ?? []).map(\.input)
            return sets.isEmpty ? nil : (workout.id, workout.startedAt, sets)
        }
        return ExerciseHistory(
            workouts, traits: traits, scale: exercise?.scale ?? .short, bodyweightLb: BodyQuery.bodyweight(in: context))
    }
}
