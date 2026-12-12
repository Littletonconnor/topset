import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Add exercise: recent exercises first, then the lifter's own, then the
/// whole catalog, searchable by name or alias ("rdl", "bench"). Tapping one
/// adds it and closes; New exercise makes one the catalog lacks.
struct ExercisePicker: View {
    let onPick: (CatalogExercise) -> Void

    @Environment(\.dismiss) private var dismiss
    @Query(ExerciseStatsQuery.recent()) private var recent: [ExerciseStats]
    @State private var query = ""
    @State private var creating = false
    /// The lifter's own exercises that log weight and reps.
    private let custom = Catalog.customExercises.filter { ExercisePicker.kinds.contains($0.tracking) }

    /// Logging is weight and reps for now, so timed and distance work waits.
    private static let kinds: Set<Tracking> = [.weightReps, .reps, .assistedReps]
    private static let loggable = Catalog.all.filter { kinds.contains($0.tracking) }

    var body: some View {
        NavigationStack {
            List {
                if query.isEmpty, !recentExercises.isEmpty {
                    Section(label: "Recent") {
                        ForEach(recentExercises) { row($0) }
                    }
                }
                if query.isEmpty, !custom.isEmpty {
                    Section(label: "Your exercises") {
                        ForEach(custom) { row($0) }
                    }
                }
                Section(query.isEmpty ? "All exercises" : "Results") {
                    ForEach(Catalog.search(query, in: query.isEmpty ? Self.loggable : custom + Self.loggable)) {
                        row($0)
                    }
                }
                Section {
                    Button("New exercise", systemImage: "plus") { creating = true }
                        .listRowBackground(Palette.surface1)
                } footer: {
                    Text("Can't find it? Make your own. It works like any other exercise.")
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search exercises")
            .navigationTitle("Add exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .sheet(isPresented: $creating) {
                NewExerciseSheet(name: query) { exercise in
                    onPick(exercise)
                    dismiss()
                }
            }
        }
    }

    private var recentExercises: [CatalogExercise] {
        recent.compactMap { Catalog.exercise($0.exerciseID) }
    }

    private func row(_ exercise: CatalogExercise) -> some View {
        Button {
            onPick(exercise)
            dismiss()
        } label: {
            HStack(spacing: Space.s3) {
                ExerciseIcon(exercise.id, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(exercise.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(exercise.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
        }
        .listRowBackground(Palette.surface1)
    }
}
