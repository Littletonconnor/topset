import DesignSystem
import SwiftUI

/// Edit for History's Strength charts: the charted lifts in order, to drag or
/// untick, and every other lift with an est. max to add. Up to five. ✓ saves.
struct StrengthChartsSheet: View {
    let available: [(id: String, name: String)]
    let onSave: ([String]) -> Void
    private let original: [String]
    @State private var chosen: [String]
    @Environment(\.dismiss) private var dismiss

    init(available: [(id: String, name: String)], chosen: [String], onSave: @escaping ([String]) -> Void) {
        self.available = available
        self.onSave = onSave
        original = chosen
        _chosen = State(initialValue: chosen)
    }

    var body: some View {
        let names = Dictionary(available.map { ($0.id, $0.name) }) { first, _ in first }
        NavigationStack {
            List {
                Section {
                    ForEach(chosen, id: \.self) { id in
                        row(id, name: names[id] ?? id, on: true)
                    }
                    .onMove { from, to in chosen.move(fromOffsets: from, toOffset: to) }
                } header: {
                    Text("Shown, in this order")
                } footer: {
                    Text("Drag to reorder. Up to \(StrengthLifts.most).")
                }
                let others = available.filter { !chosen.contains($0.id) }
                if !others.isEmpty {
                    Section("Your other lifts") {
                        ForEach(others, id: \.id) { lift in row(lift.id, name: lift.name, on: false) }
                    }
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle("Strength charts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) {
                        onSave(chosen)
                        dismiss()
                    } label: {
                        Image(systemName: "checkmark")
                    }
                    .accessibilityLabel(Text("Save"))
                    .disabled(chosen == original)
                }
            }
        }
        .presentationDetents([.large])
    }

    private func row(_ id: String, name: String, on: Bool) -> some View {
        Button {
            chosen = StrengthLifts.toggle(id, in: chosen)
        } label: {
            HStack(spacing: Space.s3) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                    .font(.title3).foregroundStyle(on ? Palette.accentText : Palette.ink3)
                    .accessibilityHidden(true)
                ExerciseIcon(id, size: 32)
                Text(verbatim: name).font(.topsetBody).foregroundStyle(Palette.ink)
                Spacer(minLength: 0)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!StrengthLifts.canToggle(id, in: chosen))
        .accessibilityAddTraits(on ? .isSelected : [])
        .cue(.selection, trigger: chosen)
    }
}
