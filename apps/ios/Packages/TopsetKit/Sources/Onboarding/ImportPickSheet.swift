import DesignSystem
import Store
import SwiftUI

/// Which exercise?: the closest catalog exercises to an imported name, ranked
/// by the same score as the guess, a search of the whole catalog, or keep it
/// as the lifter's own exercise.
struct ImportPickSheet: View {
    let name: String
    let source: HistoryFile.Source
    let candidates: [CatalogExercise]
    let all: [CatalogExercise]
    /// The current answer: an exercise id, `ImportAnswers.ownExercise`, or nil for the guess.
    let selected: String?
    let onPick: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    var body: some View {
        NavigationStack {
            List {
                if query.isEmpty {
                    SceneSection(
                        SceneCard(
                            selected.flatMap { Catalog.exercise($0)?.id } ?? candidates.first?.id ?? "barbell-row",
                            title: Text(verbatim: "“\(name)”"), detail: Text("From \(source.title)"), size: .strip))
                }
                Section {
                    ForEach(query.isEmpty ? candidates : Array(Catalog.search(query, in: all).prefix(40))) { exercise in
                        row(exercise, best: query.isEmpty && exercise.id == candidates.first?.id)
                    }
                }
                Section {
                    Button {
                        pick(ImportAnswers.ownExercise)
                    } label: {
                        Label("Keep as my own exercise", systemImage: "plus")
                            .foregroundStyle(Palette.accentText)
                    }
                }
                .listRowBackground(Palette.surface1)
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .searchable(text: $query, prompt: "Search exercises")
            .navigationTitle("Which exercise?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
    }

    private func pick(_ answer: String) {
        onPick(answer)
        dismiss()
    }

    private func row(_ exercise: CatalogExercise, best: Bool) -> some View {
        Button {
            pick(exercise.id)
        } label: {
            HStack(spacing: Space.s3) {
                ExerciseIcon(exercise.id, size: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text(exercise.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    if best {
                        Text("Best match").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                Spacer()
                if selected == exercise.id || (selected == nil && best) {
                    Image(systemName: "checkmark").foregroundStyle(Palette.accentText)
                }
            }
        }
        .listRowBackground(Palette.surface1)
    }
}
