import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// Sets, reps, weight, rest and effort for one exercise of the running
/// program, opened from the live workout. Save writes the next version from
/// the workout's week on; today's sets stay as they are in the table.
public struct FromNowOnSheet: View {
    let plan: WorkoutPlan
    let slotKey: String
    let onSaved: (ChangeEntry) -> Void

    @Environment(\.modelContext) private var context

    public init(plan: WorkoutPlan, slotKey: String, onSaved: @escaping (ChangeEntry) -> Void) {
        self.plan = plan
        self.slotKey = slotKey
        self.onSaved = onSaved
    }

    public var body: some View {
        if let prescription = ProgramBook(context: context).prescription(slotKey, in: plan) {
            SlotEditorSheet(
                prescription: prescription,
                dayName: plan.dayName,
                changeNote: String(
                    localized:
                        "Saves \(plan.fromNowOnInline) as a new version you can undo. Today's sets stay as they are.")
            ) { updated in
                let book = ProgramBook(context: context)
                if let entry = book.saveFromNowOn([ProgramBook.update(updated)], plan: plan) { onSaved(entry) }
            }
        } else {
            ContentUnavailableView(
                "Not in your program",
                systemImage: "calendar.badge.exclamationmark",
                description: Text("This exercise isn't in the running program any more."))
        }
    }
}
