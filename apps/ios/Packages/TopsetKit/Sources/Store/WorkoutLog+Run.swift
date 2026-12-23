import Contracts
import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// Saves a run as a finished workout of one exercise with one set, worked
    /// out like any other workout: its bests, and the outbox for sync. Returns
    /// nil when the entry has no distance or no time.
    @discardableResult
    public func logRun(_ entry: RunEntry) -> Workout? {
        guard entry.isComplete, let exercise = Catalog.exercise(entry.exerciseID) else { return nil }
        let end = entry.startedAt.addingTimeInterval(entry.seconds)
        let workout = Workout(name: exercise.name, startedAt: entry.startedAt)
        workout.healthWorkoutID = entry.health?.id
        workout.healthSource = entry.health?.source
        context.insert(workout)
        let plan = PrescriptionInput(sets: 1, reps: nil, rpe: nil, target: .rpe)
        let row = WorkoutExercise(exercise: exercise, position: 1, plan: plan, targetLoadLb: nil, lastTime: nil)
        row.run = entry.detail
        row.workout = workout
        context.insert(row)
        let set = WorkoutSet(
            position: 1,
            row: Prefill.Row(type: .working, loadLb: nil, reps: nil, durationS: entry.seconds, distanceM: entry.metres))
        set.completedAt = end
        set.createdAt = end
        set.updatedAt = end
        insertSet(set, into: row)
        _ = finish(workout, at: end)
        Diagnostics.note("run saved", area: "workout", ["from": .name(entry.health == nil ? "phone" : "health")])
        return workout
    }

    /// A finished run by its workout's id, to replace with a richer recording.
    public func workout(_ id: String) -> Workout? {
        var descriptor = FetchDescriptor<Workout>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }

    /// The Apple Health ids of runs already on the phone, so an import adds each once.
    public func healthRunIDs(since: Date) -> Set<String> {
        let descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate { $0.healthWorkoutID != nil && $0.startedAt >= since })
        return Set((Diagnostics.attempt { try context.fetch(descriptor) } ?? []).compactMap(\.healthWorkoutID))
    }
}
