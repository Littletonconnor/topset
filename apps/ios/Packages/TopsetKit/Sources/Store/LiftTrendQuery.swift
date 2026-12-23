import Foundation
import SwiftData
import Training

/// Reads every lift's trend for History's Lifts list.
public enum LiftTrendQuery {
    /// Each lift's sessions since a date, from finished workouts. Runs on a
    /// context of its own, off the main actor, so the list draws at once and
    /// its sparklines fill in.
    @concurrent
    public static func load(since start: Date, from container: ModelContainer) async -> [String: LiftTrend] {
        let context = ModelContext(container)
        let interval = DateInterval(start: start, end: .distantFuture)
        let workouts = Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: interval)) } ?? []
        let rows = workouts.flatMap { workout in
            workout.orderedExercises.compactMap { exercise -> LiftTrend.Entry? in
                let sets = exercise.orderedSets.filter(\.isLogged).map(\.input)
                guard !sets.isEmpty else { return nil }
                return LiftTrend.Entry(
                    exerciseID: exercise.exerciseID, workoutID: workout.id, date: workout.startedAt, sets: sets)
            }
        }
        return LiftTrend.build(
            rows, bodyweightLb: BodyQuery.bodyweight(in: context),
            exercise: { id in Catalog.exercise(id).map { ($0.traits, $0.scale) } })
    }
}
