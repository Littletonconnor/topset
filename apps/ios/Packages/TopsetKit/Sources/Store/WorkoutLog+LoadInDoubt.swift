import Foundation
import Training

/// A weight that looks mistyped: the set is logged as typed, and asks about
/// it on its own line. Its weight counts for nothing until it is fixed or confirmed.
extension WorkoutLog {
    /// Marks a logged set whose weight is far past the lift's best, and clears one that no longer is.
    func judgeLoad(of set: WorkoutSet) {
        let inDoubt = looksMistyped(set)
        if inDoubt, !set.loadInDoubt { Diagnostics.note("weight in doubt", area: "workout") }
        if set.loadInDoubt != inDoubt { set.loadInDoubt = inDoubt }
    }

    /// The lifter says the weight is right: it counts from now on, and the sets still to come take it.
    public func confirmLoad(of set: WorkoutSet) {
        guard set.loadInDoubt, let workout = set.exercise?.workout else { return }
        set.loadInDoubt = false
        set.updatedAt = .now
        commit(workout)
        Diagnostics.note("weight confirmed", area: "workout")
    }

    /// True when the set's weight is far past the lift's best before it. A weight near the planned one can't be,
    /// so a set logged as planned reads nothing.
    func looksMistyped(_ set: WorkoutSet) -> Bool {
        guard set.type.isWork, let load = set.loadLb, load >= LoadInDoubt.leastLb, let exercise = set.exercise,
            let traits = Catalog.exercise(exercise.exerciseID)?.traits
        else { return false }
        if let planned = set.plannedLoadLb, load <= planned * Self.nearPlan { return false }
        let others = exercise.sets.filter { $0.id != set.id && $0.isLogged }.counted
        let today = E1RM.best(others, tracking: traits.tracking, loadingType: traits.loadingType)?.e1rmLb
        let before = stats(of: exercise.exerciseID)?.bestE1RMLb
        // A lift never done before has only a guess to go by, and a strong lifter beats those by far.
        let best = [today, before].compactMap { $0 }.max()
        return LoadInDoubt.looksMistyped(set.input, traits: traits, bestLb: best)
    }

    /// Up to this many times its planned weight, a set needs no second look.
    private static let nearPlan = 1.2
}

extension WorkoutSet {
    /// The weight to hold a doubtful one against: the heaviest of the lift's other sets that day, else last time's.
    public func usualLoad(among sets: [WorkoutSet], lastSets: [SetInput]) -> (loadLb: Double, isToday: Bool)? {
        let others = sets.filter { $0.id != id && $0.isLogged && $0.type.isWork && !$0.loadInDoubt }
        if let today = others.compactMap(\.loadLb).max() { return (today, true) }
        return lastSets.filter(\.type.isWork).compactMap(\.loadLb).max().map { ($0, false) }
    }
}
