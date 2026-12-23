import DesignSystem
import Store
import SwiftUI

/// Add or edit one limit: where, and what to avoid. Close on the left, Save
/// in blue on the right; an existing limit can also be removed.
struct LimitEditorSheet: View {
    let original: TrainingLimit?
    let onSave: (TrainingLimit) -> Void
    var onRemove: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @State private var area: String
    @State private var note: String
    @FocusState private var focused: Field?

    private enum Field {
        case area
        case note
    }

    init(limit: TrainingLimit?, onSave: @escaping (TrainingLimit) -> Void, onRemove: (() -> Void)? = nil) {
        original = limit
        self.onSave = onSave
        self.onRemove = onRemove
        _area = State(initialValue: limit?.area ?? "")
        _note = State(initialValue: limit?.note ?? "")
    }

    var body: some View {
        NavigationStack {
            fields
                .scrollContentBackground(.hidden)
                .background(Palette.bg)
                .navigationTitle("Limit")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) {
                            dismiss()
                        } label: {
                            Label("Close", systemImage: "xmark")
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(role: .confirm, action: save) { Text("Save") }
                            .disabled(trimmed(area).isEmpty)
                    }
                }
                .onAppear { focused = original == nil ? .area : .note }
        }
        .presentationDetents([.medium])
    }

    private var fields: some View {
        Form {
            SceneSection(
                SceneCard(
                    "bodyweight-lunge", title: Text("Train around it"),
                    detail: Text("New programs and swaps avoid lifts that load it."), size: .strip))
            Section {
                TextField("Where", text: $area, prompt: Text("Left shoulder"))
                    .focused($focused, equals: .area)
                    .submitLabel(.next)
                    .onSubmit { focused = .note }
            }
            Section {
                TextField("What to avoid", text: $note, prompt: Text("No overhead pressing"), axis: .vertical)
                    .focused($focused, equals: .note)
            } footer: {
                Text("Every AI you connect reads it too.")
            }
            if original != nil, let onRemove {
                Section {
                    Button(role: .destructive) {
                        onRemove()
                        dismiss()
                    } label: {
                        Label("Remove", systemImage: "trash")
                            .font(.topsetHeadline)
                            .foregroundStyle(Palette.alert)
                            .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                    }
                }
            }
        }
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
