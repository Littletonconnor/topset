import Foundation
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

    /// The ramp this lift would get now, before its first working set.
    public func warmUpSteps(for exercise: WorkoutExercise) -> [WarmUpPlan.Step] {
        guard let catalog = Catalog.exercise(exercise.exerciseID),
            let working = exercise.orderedSets.first(where: { $0.type != .warmup })?.loadLb
        else { return [] }
        let earlier = (exercise.workout?.orderedExercises ?? [])
            .prefix { $0.id != exercise.id }
            .compactMap { Catalog.exercise($0.exerciseID) }
        let gym = Profile(context: context).current()?.defaultGym?.input ?? WeightUnit.current.standardGym
        return WarmUpPlan.steps(
            workingLb: working, exercise: catalog, warm: WarmUpPlan.isWarm(catalog, after: Array(earlier)), gym: gym)
    }

    /// Inserts the ramp before the working sets, after any warm-ups already
    /// logged, and numbers the lift's sets again from 1.
    func fillWarmUps(_ exercise: WorkoutExercise) {
        let steps = warmUpSteps(for: exercise)
        guard !steps.isEmpty else { return }
        let sets = exercise.orderedSets.filter { !$0.isDeleted }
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
