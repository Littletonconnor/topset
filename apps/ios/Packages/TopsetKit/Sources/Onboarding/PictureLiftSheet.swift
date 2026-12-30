import DesignSystem
import HistoryFiles
import SwiftUI
import Training

/// One lift read from a picture, to put right: its name, and each set's weight
/// and reps. Swipe a set to delete it; Add set puts in one the picture missed.
struct PictureLiftSheet: View {
    let onSave: (PictureLog.Lift) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var lift: PictureLog.Lift

    init(_ lift: PictureLog.Lift, onSave: @escaping (PictureLog.Lift) -> Void) {
        _lift = State(initialValue: lift)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Lift", text: $lift.name)
                }
                ForEach($lift.sets) { $set in
                    Section {
                        NumberField(
                            "Weight", value: Binding(get: { set.loadLb ?? 0 }, set: { set.loadLb = $0 > 0 ? $0 : nil }),
                            unit: WeightUnit.current.symbol, scale: WeightUnit.current.fromPounds(1), in: 0...1500
                        )
                        .swipeActions { delete(set) }
                        NumberField("Reps", count: $set.reps, in: 1...100)
                            .swipeActions { delete(set) }
                    } header: {
                        header(set)
                    }
                }
                Section {
                    Button("Add set", systemImage: "plus") { lift.addSet() }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("Fix this lift")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm, action: save) {
                        Image(systemName: "checkmark")
                    }
                    .accessibilityLabel(Text("Save"))
                    .disabled(lift.name.isEmpty)
                }
            }
        }
    }

    private func header(_ set: PictureLog.LoggedSet) -> some View {
        let number = (lift.sets.firstIndex { $0.id == set.id } ?? 0) + 1
        return HStack(spacing: Space.s1) {
            SectionLabel(set.isWarmup ? "Warm-up" : "Set \(number)")
            if set.isUnsure {
                Image(systemName: "questionmark.circle.fill")
                    .foregroundStyle(Palette.attention)
                    .accessibilityLabel(Text("Hard to read"))
            }
        }
    }

    private func delete(_ set: PictureLog.LoggedSet) -> some View {
        Button("Delete set", systemImage: "trash", role: .destructive) {
            lift.sets.removeAll { $0.id == set.id }
        }
    }

    /// Saving means every number was looked at.
    private func save() {
        for index in lift.sets.indices { lift.sets[index].isUnsure = false }
        onSave(lift)
        dismiss()
    }
}

#Preview {
    PictureLiftSheet(PictureLog.Lift(name: "Bench Press", sets: [.init(loadLb: 185, reps: 8)])) { _ in }
}
