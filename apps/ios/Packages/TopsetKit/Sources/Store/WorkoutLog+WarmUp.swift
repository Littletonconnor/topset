import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// Turns a lift's suggested warm-ups on or off: on fills in the ramp to
    /// its first working set; off takes out the warm-ups not yet logged.
    public func setWarmUps(_ exercise: WorkoutExercise, on: Bool) {
        guard let workout = exercise.workout else { return }
        removeOpenWarmUps(exercise)
        if on { fillWarmUps(exercise) }
        commit(workout)
        Diagnostics.note("warm-ups changed", area: "workout", ["on": .bool(on)])
    }

    /// Inserts a new lift's working sets, then its warm-ups when the lifter has them on.
    func insertSets(_ rows: [Prefill.Row], into entry: WorkoutExercise, athlete: Athlete?) {
        for (index, row) in rows.enumerated() {
            insertSet(WorkoutSet(position: index + 1, row: row), into: entry)
        }
        if athlete?.preferences?.suggestWarmups == true { fillWarmUps(entry) }
    }

    /// The warm-ups this lift would get now, before its first working set.
    public func warmUpSteps(for exercise: WorkoutExercise) -> [WarmUpPlan.Step] {
        warmUpSteps(for: exercise, calibrating: isCalibrating(exercise))
    }

    /// The warm-ups this lift would get now, with `calibrating` already read
    /// (`unsureLifts(in:)`), so a screen can ask without reading history.
    public func warmUpSteps(for exercise: WorkoutExercise, calibrating: Bool) -> [WarmUpPlan.Step] {
        guard let catalog = Catalog.exercise(exercise.exerciseID),
            let first = exercise.orderedSets.first(where: { $0.type.isWork }),
            let working = first.loadLb
        else { return [] }
        // A lift deleted since the last save is still in the list, with its old place.
        let lifts = (exercise.workout?.orderedExercises ?? []).filter { !$0.isDeleted }
        // Two lifts in one place come back in either order, and the warm-ups with them.
        assert(Set(lifts.map(\.position)).count == lifts.count, "Number the lifts before asking for warm-ups")
        let earlier =
            lifts
            .prefix { $0.id != exercise.id }
            .compactMap { Catalog.exercise($0.exerciseID) }
        let work = WarmUpPlan.Work(
            loadLb: working, reps: first.reps ?? 8, warm: WarmUpPlan.isWarm(catalog, after: Array(earlier)),
            calibrating: calibrating)
        return WarmUpPlan.steps(catalog, before: work, gym: gym)
    }

    /// The bar and plates the lifter loads: their default gym, else the
    /// standard gym in their unit. Reads the profile, so screens read it when
    /// the workout opens, never on a tap.
    public var gym: GymInput {
        gymInput
    }

    /// A lift Topset isn't sure of yet: its working sets move its load. Reads
    /// the lift's history, so screens use `unsureLifts(in:)` when the
    /// workout opens, never on a tap.
    public func isCalibrating(_ exercise: WorkoutExercise) -> Bool {
        calibrationState(of: exercise) != .calibrated
    }

    /// Inserts the ramp before the working sets, after any warm-ups already
    /// kept, and numbers the lift's sets again from 1. Steps at or below the
    /// heaviest warm-up already there are skipped, so the ramp carries on.
    func fillWarmUps(_ exercise: WorkoutExercise) {
        let sets = exercise.orderedSets.filter { !$0.isDeleted }
        let steps = warmUpsToAdd(for: exercise, calibrating: isCalibrating(exercise))
        guard !steps.isEmpty else { return }
        let fresh = steps.map { WorkoutSet(position: 0, row: .init(type: .warmup, loadLb: $0.loadLb, reps: $0.reps)) }
        let order = sets.filter { $0.type == .warmup } + fresh + sets.filter { $0.type != .warmup }
        for (index, set) in order.enumerated() { set.position = index + 1 }
        for set in fresh { insertSet(set, into: exercise) }
    }

    /// The warm-ups turning them on would add now: the ramp's steps above
    /// the heaviest warm-up already there. Empty when the lift needs none,
    /// such as a working weight that is just the bar.
    public func warmUpsToAdd(for exercise: WorkoutExercise, calibrating: Bool) -> [WarmUpPlan.Step] {
        let done =
            exercise.orderedSets
            .filter { !$0.isDeleted && $0.type == .warmup }
            .compactMap(\.loadLb).max() ?? 0
        return warmUpSteps(for: exercise, calibrating: calibrating).filter { $0.loadLb > done }
    }

    func removeOpenWarmUps(_ exercise: WorkoutExercise) {
        for set in exercise.orderedSets where set.type == .warmup && !set.isLogged {
            exercise.sets.removeAll { $0.id == set.id }
            context.delete(set)
        }
    }
}
