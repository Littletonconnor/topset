import Contracts
import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// Saves a run, walk or other cardio as a finished workout of one exercise
    /// with one set, worked out like any other workout: its bests, and the
    /// outbox for sync. Its route goes in a file on this phone, never in the outbox. Returns nil when the entry has no time, or is on foot with no distance.
    @discardableResult
    public func logRun(_ entry: RunEntry) -> Workout? {
        guard entry.isComplete, let exercise = Catalog.exercise(entry.exerciseID) else { return nil }
        let end = entry.startedAt.addingTimeInterval(entry.seconds)
        let workout = Workout(name: Self.name(of: exercise), startedAt: entry.startedAt)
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
            row: Prefill.Row(
                type: .working, loadLb: nil, reps: nil, durationS: entry.seconds,
                distanceM: entry.metres > 0 ? entry.metres : nil))
        set.completedAt = end
        set.createdAt = end
        set.updatedAt = end
        insertSet(set, into: row)
        _ = finish(workout, at: end)
        if let route = entry.route { routes.save(route, workoutID: workout.id, exerciseID: exercise.id) }
        Diagnostics.note("run saved", area: "workout", ["from": .name(entry.health == nil ? "phone" : "health")])
        return workout
    }

    /// "Spin class" as the lifter picked it, where the catalog says "Spin Bike".
    private static func name(of exercise: CatalogExercise) -> String {
        guard let activity = CardioActivity(rawValue: exercise.id), !activity.isOnFoot else { return exercise.name }
        return activity.title
    }

    /// Keeps how hard it felt on a finished piece of cardio, or takes it off with nil.
    public func setEffort(_ effort: CardioEffort?, on workout: Workout, exerciseID: String) {
        guard let row = workout.orderedExercises.first(where: { $0.exerciseID == exerciseID }) else {
            return
        }
        var detail = row.run ?? RunDetailRecord(avgBpm: nil, maxBpm: nil, elevationGainM: nil, splits: [])
        guard detail.effort != effort?.rawValue else { return }
        detail.effort = effort?.rawValue
        row.run = detail
        commit(workout)
        Diagnostics.note("cardio effort set", area: "workout", ["cleared": .bool(effort == nil)])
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
