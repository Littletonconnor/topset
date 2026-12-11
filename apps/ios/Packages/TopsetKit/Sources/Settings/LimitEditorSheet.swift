import DesignSystem
import Store
import SwiftUI

/// Add or edit one limit: where, and what to avoid.
struct LimitEditorSheet: View {
    let original: TrainingLimit?
    let onSave: (TrainingLimit) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var area: String
    @State private var note: String

    init(limit: TrainingLimit?, onSave: @escaping (TrainingLimit) -> Void) {
        original = limit
        self.onSave = onSave
        _area = State(initialValue: limit?.area ?? "")
        _note = State(initialValue: limit?.note ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Where", text: $area, prompt: Text("Left shoulder"))
                    TextField("What to avoid", text: $note, prompt: Text("No overhead pressing"), axis: .vertical)
                } footer: {
                    Text("Your AI reads this before suggesting exercises.")
                }
            }
            .navigationTitle(original == nil ? "Add a limit" : "Edit limit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(trimmed(area).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func save() {
        let what = trimmed(note).isEmpty ? trimmed(area) : trimmed(note)
        var limit = TrainingLimit(area: trimmed(area), note: what, since: original?.since)
        if let original { limit.id = original.id }
        onSave(limit)
        dismiss()
    }
}
