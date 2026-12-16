import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// A lift swapped in that the lifter has never done starts near its
    /// weight: its first e1RM comes from the lift it replaces through the
    /// related-lift ratios (dumbbell bench from incline bench), turned into
    /// the load for the top of its rep range at the top of its RPE, rounded
    /// down. A lift with its own history, or no relation, keeps its pre-fill.
    func startNear(_ added: WorkoutExercise, from old: WorkoutExercise) {
        guard ExerciseStatsQuery.stats(for: added.exerciseID, in: context)?.nextLoadLb == nil,
            let catalog = Catalog.exercise(added.exerciseID), catalog.tracking == .weightReps,
            let known = calibration(of: old), known.source != .floor,
            let e1rm = Swaps.firstE1rm(
                from: old.exerciseID, e1rmLb: known.e1rmLb, to: added.exerciseID,
                sex: Profile(context: context).current()?.sexRaw)
        else { return }
        let reps = Int(added.repRange?.max ?? 8)
        let rpe = added.rpeRange?.max ?? 8
        let gym = Profile(context: context).current()?.defaultGym?.input ?? WeightUnit.current.standardGym
        let load = Loads.snap(
            E1RM.loadForReps(e1rmLb: e1rm, reps: reps, rir: 10 - rpe), loadingType: catalog.loadingType, gym: gym,
            mode: .down)
        guard load > 0 else { return }
        added.targetLoadLb = load
        added.targetReason = clipped("Starting near your \(old.name): \(loadText(load)).")
        for set in added.orderedSets where set.type != .warmup && !set.isLogged { set.loadLb = load }
        Diagnostics.note("swap started from a related lift", area: "workout")
    }

    private func clipped(_ text: String) -> String {
        text.count <= 80 ? text : String(text.prefix(79)).trimmingCharacters(in: .whitespaces) + "…"
    }
}
