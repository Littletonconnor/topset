import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// While a lift finds its weight, a rated set moves the working sets
    /// still to come: an easy last warm-up raises the first working load,
    /// and a working set 2 or more points off target moves the next ones.
    /// Only sets still at the load being changed move, so a weight the
    /// lifter typed stays. Nil when nothing moved. A warm-up's rating can sit
    /// below the 6–10 scale the set stores (see `RPE.warmUpAnswers`), so it
    /// comes in as `warmupRpe`.
    @discardableResult
    public func adjustLoads(after set: WorkoutSet, warmupRpe: Double? = nil) -> LoadChange? {
        guard set.isLogged, let exercise = set.exercise, let workout = exercise.workout,
            let catalog = Catalog.exercise(exercise.exerciseID)
        else { return nil }
        let sets = exercise.orderedSets
        let later = sets.drop { $0.id != set.id }.dropFirst()
        let coming = later.filter { $0.type != .warmup && !$0.isLogged }
        let gym = Profile(context: context).current()?.defaultGym?.input ?? WeightUnit.current.standardGym
        let load: InSession.Load
        let from: Double
        if set.type == .warmup {
            guard !later.contains(where: { $0.type == .warmup }), let planned = coming.first?.loadLb else { return nil }
            from = planned
            load = InSession.afterLastWarmup(
                planned: planned, warmupRpe: warmupRpe ?? set.rpe, loadingType: catalog.loadingType, gym: gym)
        } else {
            guard let reps = set.reps, let lifted = set.loadLb, let target = Self.target(of: exercise) else {
                return nil
            }
            from = lifted
            load = InSession.nextSetLoad(
                after: InSession.Logged(reps: reps, rpe: set.rpe), target: target,
                progress: Self.progress(before: set, in: sets, target: target),
                kit: (catalog.loadingType, gym))
        }
        guard var because = load.because else { return nil }
        if set.type == .warmup, let rating = warmupRpe, let said = RPE.warmUpSaid(rating) {
            // Said the way the lifter answered: "Last warm-up had 8+ left. Starting at 80."
            because = "Last warm-up had \(said) left. Starting at \(loadText(load.loadLb))."
        }
        let moving = coming.filter { $0.loadLb == from }
        guard !moving.isEmpty else { return nil }
        let change = LoadChange(because: because, previous: moving.map { ($0, from) })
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
        before set: WorkoutSet, in sets: [WorkoutSet], target: (reps: Bounds, rpe: Bounds)
    ) -> InSession.Progress {
        let working = sets.filter { $0.type != .warmup && $0.isLogged }
        let earlier = Array(working.prefix { $0.id != set.id })
        let loads = (earlier + [set]).compactMap(\.loadLb)
        let adjustments = zip(loads, loads.dropFirst()).count { $0 != $1 }
        let settled = earlier.contains { onTarget($0, target: target) }
        return InSession.Progress(
            loadLb: set.loadLb ?? 0, first: earlier.isEmpty, adjustments: adjustments, settled: settled)
    }

    /// Within a point of target: in the rep range give or take one, rated
    /// within a point of the RPE range.
    static func onTarget(_ set: WorkoutSet, target: (reps: Bounds, rpe: Bounds)) -> Bool {
        guard let rpe = set.rpe, let reps = set.reps else { return false }
        let short = max(0, target.reps.min - Double(reps))
        let over = max(0, rpe - target.rpe.max)
        let under = short > 0 ? 0 : max(0, target.rpe.min - rpe)
        return over + short < 2 && under < 2
    }
}
