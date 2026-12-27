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
    /// What a workout started without a program is called. Friends read it as "Riley trained".
    public nonisolated static let unnamed = "Workout"
    let context: ModelContext
    /// Where this phone keeps the lifts that hurt.
    let defaults: UserDefaults
    /// Where this phone keeps the way each run went.
    let routes: RunRouteFiles
    /// The changes of the tap under way; nil outside `asOne`, where each change saves itself.
    var gathering: Gathering?
    /// What the lifts of one day read alike for their first loads; nil when each reads for itself.
    var firstReads: FirstLoadReads?

    public init(
        context: ModelContext, defaults: UserDefaults = .standard, routes: RunRouteFiles = RunRouteFiles()
    ) {
        self.context = context
        self.defaults = defaults
        self.routes = routes
    }

    /// The workout in progress, if the lifter has one: what "Resume" opens.
    public func activeWorkout() -> Workout? {
        let status = Workout.Status.inProgress.rawValue
        var descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate { $0.statusRaw == status },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }

    /// Starts a workout, or returns the one already running: there is only ever one.
    public func start(name: String = WorkoutLog.unnamed, at date: Date = .now) -> Workout {
        let watch = Stopwatch()
        if let running = activeWorkout() { return running }
        let workout = Workout(name: name, startedAt: date)
        context.insert(workout)
        commit(workout)
        followStillRunning(workout, from: date)
        Diagnostics.timing(
            "workout started", area: "workout", watch.wait(budget: Budget.openWorkout),
            ["plan": .name("freestyle")])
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
        let measure =
            stats?.nextMeasure ?? MeasureRange.starting(tracking: exercise.tracking, scale: exercise.scale)
        if measure != nil { plan.reps = nil }
        // Never logged: a light first guess, when there is one to make.
        let gym = Profile(context: context).current()?.defaultGym?.input ?? WeightUnit.current.standardGym
        let first =
            stats == nil
            ? firstLoad(exercise, target: (plan.reps?.max, plan.rpe?.max), gym: gym, on: workout.startedAt) : nil
        let back = SoreLift.step(exercise, gym: gym, in: self, on: workout.startedAt)
        let own = stats?.nextLoadLb ?? first
        let aim = (reps: plan.reps, rpeMax: plan.rpe?.max)
        let harder = back == nil ? startFromHarder(exercise, over: own, target: aim, at: (gym, workout.startedAt)) : nil
        let load = back?.loadLb ?? harder?.loadLb ?? own
        let entry = WorkoutExercise(
            exercise: exercise,
            position: (workout.exercises.map(\.position).max() ?? 0) + 1,
            plan: plan,
            targetLoadLb: load,
            lastTime: stats.flatMap { exercise.lastTimeText($0.lastSets) }
        )
        entry.measure = measure
        entry.targetReason = back?.because ?? harder?.because ?? (first != nil ? Self.firstLoadReason : nil)
        entry.workout = workout
        context.insert(entry)
        let rows =
            measure.map { Prefill.measuredSets(sets: plan.sets, loadLb: load, measure: $0) }
            ?? Prefill.workingSets(
                .init(
                    sets: plan.sets, reps: plan.reps, loadLb: load,
                    climb: back == nil && harder == nil ? stats?.nextClimb ?? Climb() : Climb()),
                last: stats?.lastSets ?? [])
        insertSets(OpeningLoad.fewer(rows, share: back?.share ?? 1), into: entry, athlete: athlete)
        commit(workout)
        return entry
    }

    /// Logs a set as shown, starts the rest timer, and saves, in one step.
    /// This is the path the 50 ms budget covers (RFC 0008, part 5).
    public func log(_ set: WorkoutSet, via: WorkoutSet.Via, restSeconds: Int, at date: Date = .now) {
        let watch = Stopwatch()
        guard !set.isLogged, let workout = set.exercise?.workout else { return }
        set.completedAt = date
        set.via = via
        set.updatedAt = date
        if restSeconds > 0 {
            workout.restEndsAt = date.addingTimeInterval(TimeInterval(restSeconds))
            workout.restTotalSeconds = restSeconds
        }
        commit(workout, at: date)
        followStillRunning(workout, from: date)
        // Inside `asOne`, the time covers the loads moved by the set too.
        afterSaving {
            Diagnostics.timing(
                "set logged", area: "workout", watch.wait(budget: Budget.logSet),
                ["via": .name(via.rawValue), "rest_seconds": .int(restSeconds)])
        }
    }

    /// Takes a logged set back to planned, keeping its numbers. The mini set
    /// or drop it planned goes with it.
    public func unlog(_ set: WorkoutSet) {
        guard set.isLogged, let workout = set.exercise?.workout else { return }
        set.completedAt = nil
        set.rpe = nil
        for part in plannedParts(after: set) { context.delete(part) }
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

    /// Records true RPE on a set, or clears it. Warm-ups never carry one.
    public func rate(_ set: WorkoutSet, rpe: Double?) {
        guard let workout = set.exercise?.workout else { return }
        set.rpe = set.type == .warmup ? nil : rpe.flatMap { RPE.isValid($0) ? $0 : nil }
        set.updatedAt = .now
        commit(workout)
    }

    /// Switches a set between warm-up and working, and moves it to where
    /// that kind goes: a new warm-up joins the warm-ups, after the last one
    /// and before the first working set; a new working set leads the working
    /// sets, after the last warm-up.
    public func setType(_ set: WorkoutSet, _ type: SetType) {
        guard set.type != type, let exercise = set.exercise, let workout = exercise.workout else { return }
        set.type = type
        if type == .warmup { set.rpe = nil }
        let rest = exercise.orderedSets.filter { $0.id != set.id }
        let index =
            type == .warmup
            ? rest.firstIndex { $0.type != .warmup } ?? rest.count
            : (rest.lastIndex { $0.type == .warmup }).map { $0 + 1 } ?? 0
        var order = rest
        order.insert(set, at: index)
        for (place, each) in order.enumerated() { each.position = place + 1 }
        commit(workout)
    }

}

extension WorkoutLog {
    /// Appends a set: a copy of the last one, or a warm-up before the first working set.
    public func addSet(to exercise: WorkoutExercise, warmup: Bool = false) {
        guard let workout = exercise.workout else { return }
        appendSet(to: exercise, warmup: warmup)
        commit(workout)
    }

    /// `addSet` without the save, so a superset's round is one write.
    func appendSet(to exercise: WorkoutExercise, warmup: Bool = false) {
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
            let rows = sets.map(\.row)
            let position = (sets.map(\.position).max() ?? 0) + 1
            insertSet(
                WorkoutSet(position: position, row: Prefill.nextRow(after: rows, reps: exercise.repRange)),
                into: exercise)
        }
    }

    /// Deletes a set, and returns what Undo needs to put it back.
    @discardableResult
    public func delete(_ set: WorkoutSet) -> DeletedSet? {
        guard let workout = set.exercise?.workout else { return nil }
        let deleted = DeletedSet(set)
        context.delete(set)
        commit(workout)
        return deleted
    }

    /// Puts a deleted set back where it was, with its numbers and check.
    public func restore(_ deleted: DeletedSet) {
        guard !deleted.exercise.isGone, let workout = deleted.exercise.workout,
            !deleted.exercise.sets.contains(where: { $0.id == deleted.id })
        else { return }
        insertSet(deleted.remade(), into: deleted.exercise)
        commit(workout)
    }

    /// Takes a lift out of the workout. A superset left with one lift is
    /// no superset, so that lift goes back to being on its own.
    public func remove(_ exercise: WorkoutExercise) {
        guard let workout = exercise.workout else { return }
        let order = workout.orderedExercises.filter { $0.id != exercise.id }
        context.delete(exercise)
        tidySupersets(order)
        commit(workout)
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
}
