import Contracts
import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// A working set harder than its target eases the working sets still to
    /// come, on every lift, so the next one lands where the plan asks: a
    /// lighter load, or fewer reps when the gym has none close enough. While
    /// Topset is `learning` the lift, a set 2 or more points too easy makes
    /// them heavier. Warm-ups are never rated, so they move nothing, and
    /// neither does a set with a later one already logged. Only sets still at
    /// the load just lifted move, so a weight the lifter typed stays. In a
    /// deload they never get heavier. Ratings are read through the lifter's
    /// rating offset. Nil when nothing moved.
    @discardableResult
    public func adjustLoads(after set: WorkoutSet, learning: Bool) -> LoadChange? {
        guard set.isLogged, set.type.isWork, !set.loadInDoubt, let exercise = set.exercise,
            let workout = exercise.workout,
            let catalog = Catalog.exercise(exercise.exerciseID), let reps = set.reps,
            let lifted = set.loadLb ?? (catalog.tracking == .reps ? 0 : nil),
            let target = Self.target(of: exercise, at: set)
        else { return nil }
        let sets = exercise.orderedSets
        let later = sets.drop { $0.id != set.id }.dropFirst().filter { $0.type.isWork }
        let coming = later.filter { $0.loadLb == set.loadLb }
        guard !coming.isEmpty, !later.contains(where: \.isLogged) else { return nil }
        let gym = gymInput.forLift(catalog)
        var progress = Self.progress(before: set, in: sets, target: target, ratingOffset: appliedOffset(for: workout))
        // A lighter session, or a lift coming back from something that hurt, stays light: an easy set is the plan.
        // A percent stays the percent: only its max moves, and only between workouts.
        progress.learning =
            learning && !workout.deload && exercise.maxLb == nil
            && !SoreLift.resting(defaults).contains(exercise.exerciseID)
        let next = InSession.nextSetLoad(
            after: InSession.Logged(reps: reps, rpe: set.rpe), target: target,
            progress: progress,
            kit: InSession.Kit(catalog.loadingType, gym, assisted: catalog.tracking == .assistedReps))
        guard let because = next.because else { return nil }
        let nextLb = max(next.loadLb, Self.provenPlan(before: set, in: sets, target: target) ?? 0)
        let change: LoadChange
        if let fewer = next.reps {
            let moving = coming.compactMap { each in each.reps.flatMap { $0 > fewer ? (set: each, reps: $0) : nil } }
            guard !moving.isEmpty else { return nil }
            change = LoadChange(because: because, loadLb: lifted, reps: fewer, previousReps: moving)
            for each in moving { each.set.reps = fewer }
        } else {
            change = LoadChange(because: because, loadLb: nextLb, previous: coming.map { ($0, lifted) })
            for each in coming { each.loadLb = nextLb }
        }
        commit(workout)
        let note: StaticString = next.reps == nil ? "loads adjusted" : "reps adjusted"
        Diagnostics.note(note, area: "workout", ["sets": .int(coming.count)])
        return change
    }

    /// The planned load, when `set` went heavier than it after an earlier set got its reps there: easing
    /// goes back to what the lifter showed today they can do, never under it. Nil otherwise.
    private static func provenPlan(
        before set: WorkoutSet, in sets: [WorkoutSet], target: (reps: Bounds, rpe: Bounds)
    ) -> Double? {
        guard let planned = set.plannedLoadLb, let lifted = set.loadLb, lifted > planned else { return nil }
        let earlier = sets.prefix { $0.id != set.id }.filter { $0.type.isWork && $0.isLogged && !$0.loadInDoubt }
        let isProven = earlier.contains { $0.loadLb == planned && Double($0.reps ?? 0) >= target.reps.min }
        return isProven ? planned : nil
    }

    /// Puts the loads and reps `adjustLoads` moved back, on sets not yet logged and still there.
    public func undo(_ change: LoadChange) {
        let loads = change.previous.filter { !$0.set.isGone && !$0.set.isLogged }
        let reps = change.previousReps.filter { !$0.set.isGone && !$0.set.isLogged }
        guard let workout = (loads.first?.set ?? reps.first?.set)?.exercise?.workout else { return }
        for (set, loadLb) in loads { set.loadLb = loadLb }
        for (set, count) in reps { set.reps = count }
        commit(workout)
    }

    /// The plan's reps and RPE. RPE defaults to 7–9 when only reps were planned.
    static func target(of exercise: WorkoutExercise) -> (reps: Bounds, rpe: Bounds)? {
        guard let reps = exercise.repRange else { return nil }
        return (reps, exercise.rpeRange ?? Bounds(min: 7, max: 9))
    }

    /// The target of one set: a first set that went a step up ahead of the
    /// rest aims for the fewer reps it starts from there, and one with reps of
    /// its own aims for those.
    static func target(of exercise: WorkoutExercise, at set: WorkoutSet) -> (reps: Bounds, rpe: Bounds)? {
        guard var target = Self.target(of: exercise) else { return nil }
        if let own = set.ownReps { return (own, target.rpe) }
        if let planned = exercise.targetLoadLb, let load = set.loadLb, exercise.scheme != .topBackoff,
            let reps = FirstSets.reps(at: load, from: planned, range: target.reps)
        {
            target.reps = reps
        }
        return target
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
            loadLb: set.loadLb ?? 0, first: earlier.isEmpty, learning: false, adjustments: adjustments,
            settled: settled, ratingOffset: ratingOffset)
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
