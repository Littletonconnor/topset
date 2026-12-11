import Foundation
import SwiftData
import Training
import os

/// Every change a lifter makes to a workout. Each method writes to the phone's
/// database on the main actor and returns at once; the screen updates from
/// that write, and the change joins the outbox for sync (RFC 0008, part 1).
@MainActor
public struct WorkoutLog {
    static let log = Logger(subsystem: "app.topset.Topset", category: "workout-log")
    let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    /// The workout in progress, if the lifter has one: what "Resume" opens.
    public func activeWorkout() -> Workout? {
        let status = Workout.Status.inProgress.rawValue
        var descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate { $0.statusRaw == status },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    /// Starts a workout, or returns the one already running: there is only ever one.
    public func start(name: String = "Workout", at date: Date = .now) -> Workout {
        if let running = activeWorkout() { return running }
        let workout = Workout(name: name, startedAt: date)
        context.insert(workout)
        commit(workout)
        followStillRunning(from: date)
        return workout
    }

    /// Adds an exercise with its sets planned and pre-filled: the progression
    /// rule's next target when there is one, else a starting plan from the
    /// lifter's goal.
    @discardableResult
    public func add(_ exercise: CatalogExercise, to workout: Workout, for athlete: Athlete?) -> WorkoutExercise {
        let stats = ExerciseStatsQuery.stats(for: exercise.id, in: context)
        let goal = athlete?.goal ?? .general
        let experience = athlete?.experience ?? .intermediate
        var plan = StartingPlan.prescription(
            goal: goal,
            experience: experience,
            mechanic: exercise.mechanic,
            loadLb: stats?.nextLoadLb
        )
        if let stats, stats.decision != .firstTime {
            plan.sets = stats.nextSets
            plan.reps = stats.nextReps ?? plan.reps
        }
        let entry = WorkoutExercise(
            exercise: exercise,
            position: (workout.exercises.map(\.position).max() ?? 0) + 1,
            plan: plan,
            targetLoadLb: stats?.nextLoadLb,
            lastTime: stats.flatMap { Prefill.lastTimeText($0.lastSets) }
        )
        entry.workout = workout
        context.insert(entry)
        let rows = Prefill.workingSets(
            sets: plan.sets, reps: plan.reps, loadLb: stats?.nextLoadLb, last: stats?.lastSets ?? [])
        for (index, row) in rows.enumerated() {
            insertSet(WorkoutSet(position: index + 1, row: row), into: entry)
        }
        commit(workout)
        return entry
    }

    /// Logs a set as shown, starts the rest timer, and saves, in one step.
    /// This is the path the 50 ms budget covers (RFC 0008, part 5).
    public func log(_ set: WorkoutSet, via: WorkoutSet.Via, restSeconds: Int, at date: Date = .now) {
        guard !set.isLogged, let workout = set.exercise?.workout else { return }
        set.completedAt = date
        set.via = via
        set.updatedAt = date
        if restSeconds > 0 {
            workout.restEndsAt = date.addingTimeInterval(TimeInterval(restSeconds))
            workout.restTotalSeconds = restSeconds
        }
        commit(workout, at: date)
        followStillRunning(from: date)
    }

    /// Moves "Workout still running" to hours after the latest set, or takes it back with nil.
    func followStillRunning(from date: Date?) {
        let enabled = Profile(context: context).current()?.preferences?.notifyStillRunning ?? true
        AppNotifications.followWorkout(lastActivity: date, enabled: enabled, now: date ?? .now)
    }

    /// Takes a logged set back to planned, keeping its numbers.
    public func unlog(_ set: WorkoutSet) {
        guard set.isLogged, let workout = set.exercise?.workout else { return }
        set.completedAt = nil
        set.rpe = nil
        commit(workout)
    }

    /// Changes a set's numbers. On a logged set this is an edit and is counted.
    public func update(_ set: WorkoutSet, loadLb: Double?, reps: Int?) {
        guard set.loadLb != loadLb || set.reps != reps, let workout = set.exercise?.workout else { return }
        set.loadLb = loadLb
        set.reps = reps
        if set.isLogged { set.editCount += 1 }
        set.updatedAt = .now
        commit(workout)
    }

    /// Records true RPE on a set, or clears it.
    public func rate(_ set: WorkoutSet, rpe: Double?) {
        guard let workout = set.exercise?.workout else { return }
        set.rpe = rpe.flatMap { RPE.isValid($0) ? $0 : nil }
        set.updatedAt = .now
        commit(workout)
    }

    /// Switches a set between warm-up and working.
    public func setType(_ set: WorkoutSet, _ type: SetType) {
        guard set.type != type, let workout = set.exercise?.workout else { return }
        set.type = type
        if type == .warmup { set.rpe = nil }
        commit(workout)
    }

    /// Appends a set: a copy of the last one, or a warm-up before the first working set.
    public func addSet(to exercise: WorkoutExercise, warmup: Bool = false) {
        guard let workout = exercise.workout else { return }
        let sets = exercise.orderedSets
        if warmup {
            let first = sets.first { $0.type != .warmup }
            let loading = Catalog.exercise(exercise.exerciseID)?.loadingType ?? .barbell
            let gym = Profile(context: context).current()?.defaultGym?.input ?? .standard
            let load = first?.loadLb.map { Loads.snap($0 * 0.6, loadingType: loading, gym: gym, mode: .down) }
            for set in sets where set.type != .warmup { set.position += 1 }
            let position = (sets.filter { $0.type == .warmup }.map(\.position).max() ?? 0) + 1
            insertSet(WorkoutSet(position: position, row: .init(type: .warmup, loadLb: load, reps: 5)), into: exercise)
        } else {
            let rows = sets.map { Prefill.Row(type: $0.type, loadLb: $0.loadLb, reps: $0.reps) }
            let position = (sets.map(\.position).max() ?? 0) + 1
            insertSet(WorkoutSet(position: position, row: Prefill.nextRow(after: rows)), into: exercise)
        }
        commit(workout)
    }

    public func delete(_ set: WorkoutSet) {
        guard let workout = set.exercise?.workout else { return }
        context.delete(set)
        commit(workout)
    }

    public func remove(_ exercise: WorkoutExercise) {
        guard let workout = exercise.workout else { return }
        context.delete(exercise)
        commit(workout)
    }

    /// Nudges the running rest timer by ±15 s; it never goes below now.
    public func adjustRest(of workout: Workout, by seconds: Int, now: Date = .now) {
        guard let ends = workout.restEndsAt else { return }
        let moved = ends.addingTimeInterval(TimeInterval(seconds))
        workout.restEndsAt = max(moved, now)
        workout.restTotalSeconds = max(1, workout.restTotalSeconds + seconds)
        save()
    }

    public func endRest(of workout: Workout) {
        workout.restEndsAt = nil
        save()
    }

    public func saveNote(_ note: String, on workout: Workout) {
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        workout.note = trimmed.isEmpty ? nil : String(trimmed.prefix(1000))
        commit(workout)
    }

    func insertSet(_ set: WorkoutSet, into exercise: WorkoutExercise) {
        set.exercise = exercise
        context.insert(set)
    }

    /// Marks the workout changed, queues it for sync and saves, in one step.
    func commit(_ workout: Workout, at date: Date = .now) {
        workout.touch(at: date)
        Outbox.enqueue(.putSession, recordID: workout.id, in: context, at: date)
        save()
    }

    func save() {
        do {
            try context.save()
        } catch {
            Self.log.error("Could not save: \(error.localizedDescription, privacy: .public)")
        }
    }
}
