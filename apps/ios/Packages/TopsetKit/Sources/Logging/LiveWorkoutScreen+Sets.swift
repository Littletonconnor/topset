import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// Sets… from a lift's ⋯ menu: the set style, for today or from now on.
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
                editInProgram: {
                    if let plan, let slotKey = exercise.slotKey {
                        sheet = .link(.editFromNowOn(plan, slotKey: slotKey))
                    }
                },
                done: { setStyle($0, on: exercise, for: $1) }
            )
        )
    }

    /// Today's sets take the chosen style; from now on, the program's slot
    /// does too, with Undo.
    func setStyle(_ choice: SetsSheet.Choice, on exercise: WorkoutExercise, for howLong: HowLong) {
        guard choice != SetsSheet.Choice(exercise) else { return }
        Motion.animate(.layout) {
            log.setScheme(choice.settings, on: exercise)
        }
        guard howLong == .fromNowOn, let plan, let slotKey = exercise.slotKey else { return }
        let change = ChangeOp.updatePrescription(slotKey: slotKey, set: choice.patch)
        if let entry = ProgramBook(context: context).saveFromNowOn([change], plan: plan) {
            savedFromNowOn(entry)
        }
    }
}
