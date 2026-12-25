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
        // Three reads however many workouts there are: walking each workout's lifts and sets reads the store
        // once for every one of them, hundreds of times over six months.
        var finished = WorkoutQuery.completed(in: interval)
        finished.relationshipKeyPathsForPrefetching = [\.exercises]
        let workouts = Diagnostics.attempt { try context.fetch(finished) } ?? []
        let logged = WorkoutQuery.logged(
            Diagnostics.attempt { try context.fetch(WorkoutQuery.sets(in: interval)) } ?? [])
        let rows = workouts.flatMap { workout in
            workout.orderedExercises.compactMap { exercise -> LiftTrend.Entry? in
                let sets = (logged[exercise.persistentModelID] ?? []).map(\.input)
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
