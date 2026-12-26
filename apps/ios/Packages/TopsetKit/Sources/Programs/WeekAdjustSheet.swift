import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// "Change this week only": fewer or more sets, or a lighter or heavier
/// load, for one exercise in this week's session. The plan stays as it is.
struct WeekAdjustSheet: View {
    /// The exercise as this week has it now.
    let prescription: Prescription
    let week: Int
    let onSave: ([AdjustOp]) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var setsDelta = 0
    @State private var loadPct = 0

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SlotHeader(prescription: prescription, line: "Now \(PlanText.line(prescription))")
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
                Section {
                    Stepper(value: $setsDelta, in: -min(3, prescription.sets - 1)...2) {
                        LabeledContent("Sets", value: "\(prescription.sets + setsDelta)")
                    }
                    Stepper(value: $loadPct, in: -30...10, step: 5) {
                        LabeledContent(
                            "Weight", value: loadPct == 0 ? "As planned" : "\(loadPct > 0 ? "+" : "−")\(abs(loadPct))%")
                    }
                } footer: {
                    Text(verbatim: "Week \(week) only. The plan stays as it is.")
                }
            }
            .navigationTitle("This week only")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) {
                        onSave(changes)
                        dismiss()
                    } label: {
                        Image(systemName: "checkmark")
                    }
                    .accessibilityLabel(Text("Save"))
                    .disabled(changes.isEmpty)
                }
            }
            .cue(.selection, trigger: setsDelta + loadPct)
        }
        .presentationDetents([.medium])
        .interactiveDismissDisabled(!changes.isEmpty)
    }

    private var changes: [AdjustOp] {
        var changes: [AdjustOp] = []
        if setsDelta != 0 { changes.append(.changeSets(slotKey: prescription.slotKey, delta: setsDelta)) }
        if loadPct != 0 { changes.append(.scaleLoad(slotKey: prescription.slotKey, pct: loadPct)) }
        return changes
    }
}
