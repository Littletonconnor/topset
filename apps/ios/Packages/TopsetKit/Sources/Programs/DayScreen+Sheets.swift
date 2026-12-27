import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// The sheets a day's actions open: sets, reps and weight, the exercise
/// chooser and how long its pick stays, and Ask your AI.
extension DayScreen {
    /// The sheets the day's actions open, over the page.
    func editSheets(_ page: some View) -> some View {
        page
            .sheet(item: $editing) { row in
                SlotEditorSheet(
                    edit(row), dayName: day.name,
                    changeNote: String(localized: "Changes \(fromNowOn ?? "your program"). You can undo it.")
                ) { save($0, $1) }
            }
            .sheet(item: $swapping, onDismiss: askAboutSwap) { row in
                ExerciseChooser(
                    mode: .swap(replacing: row.planned),
                    suggestions: Catalog.alternatives(to: row.planned.exerciseID, fit: .lifter(in: context))
                ) { picked in
                    swap = picked.first.map { (row, $0) }
                }
            }
            .asksHowLong(isPresented: $asksHowLong, in: .programDay) { finishSwap($0) }
            .sheet(item: $asking, onDismiss: openConnectIfAsked) { topic in
                AskAISheet(topic: topic) {
                    connectAfterAsk = true
                    asking = nil
                }
            }
    }
}
