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
        guard let catalog = Catalog.exercise(exercise.exerciseID),
            let first = exercise.orderedSets.first(where: { $0.type != .warmup }),
            let working = first.loadLb
        else { return [] }
        let earlier = (exercise.workout?.orderedExercises ?? [])
            .prefix { $0.id != exercise.id }
            .compactMap { Catalog.exercise($0.exerciseID) }
        let gym = Profile(context: context).current()?.defaultGym?.input ?? WeightUnit.current.standardGym
        let work = WarmUpPlan.Work(
            loadLb: working, reps: first.reps ?? 8, warm: WarmUpPlan.isWarm(catalog, after: Array(earlier)),
            calibrating: isCalibrating(exercise))
        return WarmUpPlan.steps(catalog, before: work, gym: gym)
    }

    /// A lift Topset isn't sure of yet: its last
    /// warm-up asks for RPE. Worked out once per lift per workout, since it
    /// reads only sessions from before the workout began, so a tap reads it
    /// from memory.
    public func isCalibrating(_ exercise: WorkoutExercise) -> Bool {
        let key = CalibrationCache.key(exercise)
        if let state = CalibrationCache.states[key] { return state != .calibrated }
        let state = calibration(of: exercise)?.state ?? .finding
        CalibrationCache.states[key] = state
        return state != .calibrated
    }

    /// Inserts the ramp before the working sets, after any warm-ups already
    /// kept, and numbers the lift's sets again from 1. Steps at or below the
    /// heaviest warm-up already there are skipped, so the ramp carries on.
    func fillWarmUps(_ exercise: WorkoutExercise) {
        let sets = exercise.orderedSets.filter { !$0.isDeleted }
        let done = sets.filter { $0.type == .warmup }.compactMap(\.loadLb).max() ?? 0
        let steps = warmUpSteps(for: exercise).filter { $0.loadLb > done }
        guard !steps.isEmpty else { return }
        let fresh = steps.map { WorkoutSet(position: 0, row: .init(type: .warmup, loadLb: $0.loadLb, reps: $0.reps)) }
        let order = sets.filter { $0.type == .warmup } + fresh + sets.filter { $0.type != .warmup }
        for (index, set) in order.enumerated() { set.position = index + 1 }
        for set in fresh { insertSet(set, into: exercise) }
    }

    private func removeOpenWarmUps(_ exercise: WorkoutExercise) {
        for set in exercise.orderedSets where set.type == .warmup && !set.isLogged {
            exercise.sets.removeAll { $0.id == set.id }
            context.delete(set)
        }
    }
}
