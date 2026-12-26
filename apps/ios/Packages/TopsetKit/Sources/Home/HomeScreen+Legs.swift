import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// Leg day too close to a long run: one tap gives the legs their day, with Undo.
extension HomeScreen {
    func fix(_ legs: LegsAfterRun, _ fix: LegsAfterRun.Fix) {
        guard let program = activeProgram else { return }
        let entries = Motion.animate(.layout) {
            self.legs = nil
            return ProgramBook(context: context).fix(legs, fix, in: program, at: now)
        }
        // Going first is starting it: the leg day waits its turn.
        if case .first(let day) = fix { return onRoute(.startDay(day)) }
        guard !entries.isEmpty else { return }
        // One toast at a time: a finding still held by the last one is cleared for good.
        commitClearing()
        toast = .undo(LegsText.done(fix, of: legs)) { [context] in
            Motion.animate(.layout) {
                let book = ProgramBook(context: context)
                for entry in entries { book.undo(entry) }
            }
        }
    }
}

extension WaitingItem {
    /// A leg day a run asks to change: the pill does the best thing about it, the row opens every choice.
    static func legs(_ legs: LegsAfterRun, fix: @escaping () -> Void, choices: @escaping () -> Void) -> WaitingItem {
        WaitingItem(
            id: "legs-after-run", title: LegsText.title(legs), detail: LegsText.detail(legs),
            button: LegsText.button(legs.best), mark: ExerciseIcon(RunExercises.outdoor, size: WaitingRow.mark),
            more: choices, open: fix)
    }
}
