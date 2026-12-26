import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// Sets… from a lift's ⋯ menu: today's set style, and keeping it in the
/// program from now on when the lifter asks.
extension LiveWorkoutScreen {
    func setsSheet(_ exercise: WorkoutExercise) -> some View {
        let tracking = Catalog.exercise(exercise.exerciseID)?.tracking
        let countsReps = tracking == nil || tracking == .weightReps || tracking == .reps
        return SetsSheet(
            exercise: exercise,
            gym: Profile(context: context).gym,
            takesStyle: countsReps && exercise.superset == nil,
            warmsUp: Self.warmsUp(exercise),
            loadMode: exercise.canSwitchLoad ? exercise.loadMode : nil,
            canSuperset: !supersetCandidates(for: [exercise]).isEmpty,
            inProgram: exercise.slotKey.map { plan?.slotKeys.contains($0) ?? false } ?? false,
            actions: SetsSheet.Actions(
                warmUp: { sheet = .warmUp(exercise) },
                addsWeight: { adds in Motion.animate(.layout) { log.setAddsWeight(adds, on: exercise) } },
                superset: { sheet = .superset(exercise) },
                done: { choice, keep in setStyle(choice, on: exercise, keep: keep) }
            )
        )
    }

    /// Today's sets take the chosen style; with Keep in program, the
    /// program's slot does too, from now on, with Undo.
    func setStyle(_ choice: SetsSheet.Choice, on exercise: WorkoutExercise, keep: Bool) {
        if choice != SetsSheet.Choice(exercise) {
            Motion.animate(.layout) {
                log.setScheme(choice.settings, on: exercise)
            }
        }
        guard keep, let plan, let slotKey = exercise.slotKey else { return }
        let change = ChangeOp.updatePrescription(slotKey: slotKey, set: choice.patch)
        if let entry = ProgramBook(context: context).saveFromNowOn([change], plan: plan) {
            savedFromNowOn(entry)
        }
    }
}
