import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// While a lift finds its weight, a working set 2 or more points off
    /// target moves the working sets still to come. Warm-ups are never rated,
    /// so they move nothing. Only sets still at the load being changed move,
    /// so a weight the lifter typed stays. In a deload they never get heavier.
    /// Ratings are read through the lifter's rating offset. Nil when nothing moved.
    @discardableResult
    public func adjustLoads(after set: WorkoutSet) -> LoadChange? {
        guard set.isLogged, set.type.isWork, let exercise = set.exercise, let workout = exercise.workout,
            let catalog = Catalog.exercise(exercise.exerciseID), let reps = set.reps, let lifted = set.loadLb,
            let target = Self.target(of: exercise)
        else { return nil }
        let sets = exercise.orderedSets
        let later = sets.drop { $0.id != set.id }.dropFirst()
        let coming = later.filter { $0.type.isWork && !$0.isLogged }
        let gym = Profile(context: context).current()?.defaultGym?.input ?? WeightUnit.current.standardGym
        let from = lifted
        let load = InSession.nextSetLoad(
            after: InSession.Logged(reps: reps, rpe: set.rpe), target: target,
            progress: Self.progress(
                before: set, in: sets, target: target, ratingOffset: appliedOffset(for: workout)),
            kit: InSession.Kit(catalog.loadingType, gym, assisted: catalog.tracking == .assistedReps))
        guard let because = load.because else { return nil }
        // A lighter session stays light: an easy set there is the plan.
        let harder = catalog.tracking == .assistedReps ? load.loadLb < from : load.loadLb > from
        guard !(workout.deload && harder) else { return nil }
        let moving = coming.filter { $0.loadLb == from }
        guard !moving.isEmpty else { return nil }
        let change = LoadChange(because: because, loadLb: load.loadLb, previous: moving.map { ($0, from) })
        for next in moving { next.loadLb = load.loadLb }
        commit(workout)
        Diagnostics.note("loads adjusted", area: "workout", ["sets": .int(moving.count)])
        return change
    }

    /// Puts the loads `adjustLoads` moved back, on sets not yet logged.
    public func undo(_ change: LoadChange) {
        let still = change.previous.filter { !$0.set.isLogged }
        guard let workout = still.first?.set.exercise?.workout else { return }
        for (set, loadLb) in still { set.loadLb = loadLb }
        commit(workout)
    }

    /// The plan's reps and RPE. RPE defaults to 7–9 when only reps were planned.
    static func target(of exercise: WorkoutExercise) -> (reps: Bounds, rpe: Bounds)? {
        guard let reps = exercise.repRange else { return nil }
        return (reps, exercise.rpeRange ?? Bounds(min: 7, max: 9))
    }

    /// Today's working sets before `set`: whether it's the first, how many
    /// times the load already changed, and whether one landed on target.
    static func progress(
        before set: WorkoutSet, in sets: [WorkoutSet], target: (reps: Bounds, rpe: Bounds), ratingOffset: Double = 0
    ) -> InSession.Progress {
        let working = sets.filter { $0.type.isWork && $0.isLogged }
        let earlier = Array(working.prefix { $0.id != set.id })
        let loads = (earlier + [set]).compactMap(\.loadLb)
        let adjustments = zip(loads, loads.dropFirst()).count { $0 != $1 }
        let settled = earlier.contains { onTarget($0, target: target) }
        return InSession.Progress(
            loadLb: set.loadLb ?? 0, first: earlier.isEmpty, adjustments: adjustments, settled: settled,
            ratingOffset: ratingOffset)
    }

    /// Within a point of target: in the rep range give or take one, rated
    /// within a point of the RPE range. RPE 6 at the top of the range is
    /// open-ended, so it reads a point easier.
    static func onTarget(_ set: WorkoutSet, target: (reps: Bounds, rpe: Bounds)) -> Bool {
        guard let rpe = set.rpe, let reps = set.reps else { return false }
        let short = max(0, target.reps.min - Double(reps))
        let over = max(0, rpe - target.rpe.max)
        let open = InSession.openEnded(InSession.Logged(reps: reps, rpe: rpe), target: target)
        let under = short > 0 ? 0 : max(0, target.rpe.min - rpe + open)
        return over + short < 2 && under < 2
    }
}
