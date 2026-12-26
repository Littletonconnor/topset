import Store
import SwiftUI
import Training

extension LiveWorkoutScreen {
    /// What Why this weight reads for a lift, from what the workout read when it opened.
    func whyFacts(_ entry: WorkoutProgress.Entry) -> WhyThisWeight.Facts {
        let item = entry.exercise
        let id = item.exerciseID
        let calibration = calibrations[id]
        let last = decided[id].flatMap { $0.because == item.targetReason ? $0 : nil }
        let hasLoad =
            (entry.sets.first(where: { !$0.isLogged && $0.type.isWork })?.loadLb ?? item.targetLoadLb) != nil
        return WhyThisWeight.Facts(
            // A percent of a max the lifter knows leaves nothing to find.
            learning: item.maxLb == nil ? calibration?.state : nil,
            source: calibration?.source,
            fromName: calibration?.fromExerciseId.flatMap { Catalog.exercise($0)?.name },
            hasLoad: hasLoad,
            reps: item.repRange,
            rpe: item.rpeMin.flatMap { low in item.rpeMax.map { Bounds(min: low, max: $0) } },
            reason: item.targetReason,
            decision: last?.decision,
            oneSetAtATime: last?.oneSetAtATime ?? false,
            deload: item.workout?.deload ?? false,
            back: backFromBreak.contains(id),
            onBlocks: ExerciseMenu.onBlocks(entry, gym: gym),
            linear: isLinear(id),
            effort: effort
        )
    }

    /// A new lifter's barbell compound adds weight before reps.
    private func isLinear(_ id: String) -> Bool {
        guard let catalog = Catalog.exercise(id) else { return false }
        return linearFor(
            experience: athlete?.experience.rawValue, loadingType: catalog.loadingType,
            compound: catalog.mechanic == .compound)
    }
}
