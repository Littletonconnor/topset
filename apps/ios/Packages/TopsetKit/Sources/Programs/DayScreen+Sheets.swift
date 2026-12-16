import Contracts
import Foundation
import Store
import SwiftUI

/// The sheets a day's actions open: this week's sets and weight, sets and
/// reps for the program, the exercise chooser, and Ask your AI.
extension DayScreen {
    /// The sheets the day's actions open, over the page.
    func editSheets(_ page: some View) -> some View {
        page
            .sheet(item: $adjusting) { prescription in
                WeekAdjustSheet(prescription: prescription, week: week) { changeThisWeek($0) }
            }
            .sheet(item: $editing) { prescription in
                SlotEditorSheet(prescription: prescription, dayName: day.name) { updated in
                    saveForProgram { $0.update(updated) }
                }
            }
            .sheet(item: $swapping) { request in
                ExerciseChooser(
                    mode: .swap(replacing: request.prescription),
                    suggestions: Catalog.alternatives(
                        to: request.prescription.exerciseID, fit: .lifter(in: context))
                ) { picked in
                    if let exercise = picked.first { swap(request, to: exercise) }
                }
            }
            .sheet(item: $asking, onDismiss: openConnectIfAsked) { topic in
                AskAISheet(topic: topic) {
                    connectAfterAsk = true
                    asking = nil
                }
            }
    }
}
