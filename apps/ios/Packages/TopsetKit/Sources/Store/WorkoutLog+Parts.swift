import Contracts
import Foundation
import SwiftData
import Training

/// Rest-pause, myo-reps and drop sets. Each working set's mini sets or drops
/// are rows of their own right after it, planned one at a time as the set
/// before is logged, so myo-reps stop once a mini comes in short. Progression
/// and the set counts read the working sets only.
extension WorkoutLog {
    /// Plans the next mini set or drop after `set` when its lift's style asks
    /// for one, from the numbers on `set` as they will be logged. A part
    /// skipped for a later working set goes. Saves nothing: logging the set
    /// saves it all.
    public func planPart(after set: WorkoutSet) {
        guard set.type.isWork || set.type.isPart, let exercise = set.exercise, let style = exercise.style else {
            return
        }
        // A mini set or drop skipped for the next working set goes.
        let skipped = exercise.orderedSets.filter {
            set.type.isWork && $0.position < set.position && $0.type.isPart && !$0.isLogged
        }
        for part in skipped { context.delete(part) }
        let sets = exercise.orderedSets.filter { each in !skipped.contains { $0.id == each.id } }
        guard let index = sets.firstIndex(where: { $0.id == set.id }) else { return }
        if sets.indices.contains(index + 1), sets[index + 1].type.isPart { return }
        guard let headIndex = sets[...index].lastIndex(where: { $0.type.isWork }) else { return }
        let head = sets[headIndex]
        let parts = Array(sets[(headIndex + 1)..<(index + 1)])
        guard style.wantsAnotherPart(parts.map { $0.reps ?? 0 }) else { return }
        let row = partRow(style, head: head, last: parts.last, exercise: exercise)
        for later in sets where later.position > set.position { later.position += 1 }
        insertSet(WorkoutSet(position: set.position + 1, row: row), into: exercise)
        Diagnostics.note("set part planned", area: "workout", ["style": .name(style.kind.rawValue)])
    }

    /// The mini sets or drops still planned right after `set`, which go when
    /// it is taken back or the style changes.
    func plannedParts(after set: WorkoutSet) -> [WorkoutSet] {
        guard let sets = set.exercise?.orderedSets, let index = sets.firstIndex(where: { $0.id == set.id }) else {
            return []
        }
        return Array(sets[(index + 1)...].prefix { $0.type.isPart && !$0.isLogged })
    }

    /// Changes how today's sets of `exercise` are done. Mini sets and drops
    /// not logged yet go; the next working set logged plans the new style's.
    public func setScheme(_ settings: SchemeSettings, on exercise: WorkoutExercise) {
        guard let workout = exercise.workout else { return }
        exercise.takeStyle(settings)
        for set in exercise.sets where set.type.isPart && !set.isLogged { context.delete(set) }
        commit(workout)
    }

    /// A part's numbers: a mini at the working set's weight, about a third
    /// of its reps for rest-pause and 3 to 5 for myo-reps, then as many as
    /// the mini before; a drop lighter than the set before by the style's
    /// percent, snapped down to what the gym can load, at its reps.
    private func partRow(_ style: SetStyle, head: WorkoutSet, last: WorkoutSet?, exercise: WorkoutExercise)
        -> Prefill.Row
    {
        let before = last ?? head
        switch style.kind {
        case .restPause, .myoReps:
            let first =
                style.kind == .restPause
                ? max(1, Int((Double(head.reps ?? 6) / 3).rounded()))
                : min(5, max(SetStyle.myoLastReps, (head.reps ?? 15) / 4))
            return Prefill.Row(type: .mini, loadLb: head.loadLb, reps: last?.reps ?? first)
        case .drop:
            let loading = Catalog.exercise(exercise.exerciseID)?.loadingType ?? .machine
            let gym = Profile(context: context).current()?.defaultGym?.input ?? WeightUnit.current.standardGym
            let share = 1 - Double(style.dropPct ?? 20) / 100
            let load = before.loadLb.map { Loads.snap($0 * share, loadingType: loading, gym: gym, mode: .down) }
            return Prefill.Row(type: .drop, loadLb: load, reps: before.reps)
        }
    }
}
