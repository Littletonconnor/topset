import Contracts
import DesignSystem
import Store
import SwiftUI

/// A workout missed this week: one tap does the best thing about it, with Undo.
extension HomeScreen {
    func fix(_ missed: MissedDay, _ fix: MissedDay.Fix) {
        guard let program = activeProgram else { return }
        let book = ProgramBook(context: context)
        let entries = Motion.animate(.layout) {
            self.missed = nil
            return book.fix(missed.day, fix, in: program, at: now)
        }
        guard !entries.isEmpty else { return }
        // One toast at a time: a finding still held by the last one is cleared for good.
        commitClearing()
        toast = .undo(MissedText.done(missed.day, fix, today: missed.today)) { [context] in
            Motion.animate(.layout) {
                let book = ProgramBook(context: context)
                for entry in entries { book.undo(entry) }
            }
        }
    }
}
