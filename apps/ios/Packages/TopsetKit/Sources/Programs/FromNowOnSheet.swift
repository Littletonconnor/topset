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
    @Query(ProgramQuery.all()) private var programs: [Program]

    public init(plan: WorkoutPlan, slotKey: String, onSaved: @escaping (ChangeEntry) -> Void) {
        self.plan = plan
        self.slotKey = slotKey
        self.onSaved = onSaved
    }

    public var body: some View {
        let program = programs.first { $0.id == plan.programID }
        if let prescription = program?.current?.plan.prescription(slotKey) {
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
            EmptyPage(
                "front-rack-carry", title: Text("Only in today's workout"),
                detail: Text("To train it every week, add it to a day in your program."))
        }
    }
}
