import DesignSystem
import Store
import SwiftUI
import Training

/// The coach's part of a finished week: its answer while it waits for one, and what its fix did after.
extension WeekReview {
    /// The coach's answer, read as Today's row reads it.
    func coachRow(_ advice: CoachAdvice, open: @escaping () -> Void) -> some View {
        WaitingRow(
            WaitingItem(
                id: "coach", title: CoachText.title(advice.answer), detail: CoachText.detail(advice.answer),
                button: String(localized: "See"),
                mark: Group {
                    if let lift = advice.problemLift {
                        ExerciseIcon(lift, size: WaitingRow.mark)
                    } else {
                        RowIcon(advice.symbol)
                    }
                }, open: open)
        )
        .cardSurface()
    }

    /// What the coach's fix did, and the set that will show it worked. It stays with the week.
    func takenNotice(_ taken: CoachMemory.Taken) -> some View {
        let words = CoachText.done(taken)
        return Notice(
            .info, systemImage: "checkmark.circle", title: Text(verbatim: words.title),
            detail: words.detail.map { Text(verbatim: $0) }
        ) {
            if program.isInUse, ProgramBook(context: context).canUndo(taken) {
                Button("Undo") { undo(taken) }.buttonStyle(.pill)
            }
        }
    }
}
