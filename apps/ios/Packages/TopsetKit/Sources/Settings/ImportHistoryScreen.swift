import DesignSystem
import Store
import SwiftData
import SwiftUI

/// You › Your data › Import history: every file brought in, newest first.
/// Long-press or swipe one to undo it, which removes its workouts here, on
/// the server and from your AI's view.
struct ImportHistoryScreen: View {
    let onImport: () -> Void

    @Environment(\.modelContext) private var context
    @Query(HistoryImporter.history) private var batches: [ImportBatch]
    @State private var undoing: ImportBatch?

    var body: some View {
        Form {
            Section {
                Button("Import a file", systemImage: "square.and.arrow.down", action: onImport)
            } footer: {
                Text("From MacroFactor, Strong, Hevy, Fitbod, or a CSV with a row per set.")
            }
            if !batches.isEmpty {
                Section(label: "Imported") {
                    ForEach(batches) { batch in
                        row(batch)
                            .swipeActions { undoButton(batch) }
                            .contextMenu { undoButton(batch) }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Import history")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(
            "Undo this import?", isPresented: .init(get: { undoing != nil }, set: { if !$0 { undoing = nil } }),
            titleVisibility: .visible, presenting: undoing
        ) { batch in
            Button("Remove \(batch.workoutCount) workouts", role: .destructive) {
                HistoryImporter(context: context).undo(batch)
            }
        } message: { _ in
            Text("They leave this phone and your AI's view. Workouts you logged in Topset stay.")
        }
    }

    private func row(_ batch: ImportBatch) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(batch.source.title) · \(batch.workoutCount) workouts").foregroundStyle(Palette.ink)
            Text(verbatim: "\(batch.firstDate) to \(batch.lastDate) · \(batch.fileName)")
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
        }
    }

    private func undoButton(_ batch: ImportBatch) -> some View {
        Button("Undo import", systemImage: "arrow.uturn.backward", role: .destructive) { undoing = batch }
    }
}
