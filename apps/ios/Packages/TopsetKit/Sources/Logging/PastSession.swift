import Foundation
import Store
import SwiftData
import Training

/// One earlier time an exercise was done, as the workout page lists it:
/// "Mon Dec 7 · RPE 8–9", "230 × 6 · 6 · 5 · 5", "max 268".
struct PastSession: Identifiable, Hashable {
    let id: String
    let date: Date
    let sets: String
    let effort: String?
    /// "max 268": the session's best estimated one-rep max, in pounds.
    let max: String?

    /// The last `limit` finished workouts with this exercise, newest first,
    /// read once when its page appears.
    static func recent(
        _ exerciseID: String, before date: Date, in context: ModelContext, limit: Int = 3
    ) -> [PastSession] {
        var descriptor = WorkoutQuery.completed()
        descriptor.fetchLimit = 120
        let workouts = (try? context.fetch(descriptor)) ?? []
        let catalog = Catalog.exercise(exerciseID)
        var found: [PastSession] = []
        for workout in workouts where workout.startedAt < date {
            guard let exercise = workout.exercises.first(where: { $0.exerciseID == exerciseID }) else { continue }
            let sets = exercise.orderedSets.filter { $0.isLogged && $0.type != .warmup }.map(\.input)
            guard let line = ExerciseReadout.line(sets) else { continue }
            found.append(
                PastSession(
                    id: exercise.id, date: workout.startedAt, sets: line, effort: ExerciseReadout.effort(sets),
                    max: catalog.flatMap { best(sets, tracking: $0.tracking, loadingType: $0.loadingType) }
                ))
            if found.count == limit { break }
        }
        return found
    }

    private static func best(_ sets: [SetInput], tracking: Tracking, loadingType: LoadingType) -> String? {
        let estimates = sets.compactMap { try? E1RM.estimate($0, tracking: tracking, loadingType: loadingType).get() }
        return estimates.map(\.e1rmLb).max().map { "max \(Int($0.rounded()))" }
    }
}
