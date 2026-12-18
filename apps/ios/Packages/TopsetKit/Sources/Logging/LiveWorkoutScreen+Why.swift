import Store
import SwiftUI
import Training

extension LiveWorkoutScreen {
    /// What Why this weight reads for a lift, from what the workout read when it opened.
    func whyFacts(_ entry: WorkoutProgress.Entry) -> WhyThisWeight.Facts {
        let item = entry.exercise
        let id = item.exerciseID
        let calibration = calibrations[id]
        let last = decided[id]
        let hasLoad =
            (entry.sets.first(where: { !$0.isLogged && $0.type != .warmup })?.loadLb ?? item.targetLoadLb) != nil
        return WhyThisWeight.Facts(
            learning: calibration?.state,
            source: calibration?.source,
            fromName: calibration?.fromExerciseId.flatMap { Catalog.exercise($0)?.name },
            hasLoad: hasLoad,
            reps: item.repRange,
            rpe: item.rpeMin.flatMap { low in item.rpeMax.map { Bounds(min: low, max: $0) } },
            reason: item.targetReason,
            decision: last.flatMap { $0.because == item.targetReason ? $0.decision : nil },
            deload: item.workout?.deload ?? false,
            back: backFromBreak.contains(id),
            onBlocks: ExerciseMenu.onBlocks(entry, gym: gym)
        )
    }
}
