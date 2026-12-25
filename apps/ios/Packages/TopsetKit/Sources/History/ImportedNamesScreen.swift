import DesignSystem
import HistoryFiles
import Store
import SwiftData
import SwiftUI

/// Names to check: each imported name Topset wasn't sure of, beside the
/// exercise its sets went in as. A change moves those sets at once. Done
/// keeps the answers, so the next file from the same app asks nothing.
struct ImportedNamesScreen: View {
    /// Opened from the row at the top of History.
    struct Route: Hashable {}

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(HistoryImporter.unchecked) private var batches: [ImportBatch]
    @State private var picking: Picked?

    /// A name whose Which exercise? sheet is open, and the import it came with.
    private struct Picked: Identifiable {
        let name: ImportedName
        let batch: ImportBatch
        var id: String { batch.id + name.id }
    }

    private var rows: [Picked] { batches.flatMap { batch in batch.names.map { Picked(name: $0, batch: batch) } } }

    var body: some View {
        let rows = rows
        let guessed = rows.filter { !$0.name.isOwn }
        let own = rows.filter(\.name.isOwn)
        Form {
            SceneSection(
                SceneCard(
                    guessed.first?.name.exerciseID ?? "barbell-row", title: Text("Same lift, one name"),
                    detail: Text("So each lift keeps all its history."), size: .strip))
            if !guessed.isEmpty {
                Section(label: "Best guesses") { ForEach(guessed) { row($0) } }
            }
            if !own.isEmpty {
                Section(label: "Kept as your own") { ForEach(own) { row($0) } }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Names to check")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            PrimaryButton("These are right") {
                let importer = HistoryImporter(context: context)
                for batch in batches { importer.confirmNames(in: batch) }
                dismiss()
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
        .sheet(item: $picking) { picked in
            let importer = HistoryImporter(context: context)
            ImportedNameSheet(
                name: picked.name, source: picked.batch.source, candidates: importer.candidates(for: picked.name.name),
                all: importer.exercises
            ) { move(picked, to: $0) }
            .presentationDetents([.medium, .large])
        }
    }

    private func move(_ picked: Picked, to answer: String) {
        let touched = HistoryImporter(context: context).move(picked.name, in: picked.batch, to: answer)
        Task { await WorkoutLog(context: context).refigure(touched) }
    }

    private func row(_ item: Picked) -> some View {
        Button {
            picking = item
        } label: {
            HStack(spacing: Space.s3) {
                ExerciseIcon(item.name.exerciseID, size: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: Catalog.exercise(item.name.exerciseID)?.name ?? item.name.name)
                        .font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text("“\(item.name.name)”, ^[\(item.name.sets) set](inflect: true)")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Text("Change").foregroundStyle(.tint)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Picks another exercise for these sets")
    }
}
