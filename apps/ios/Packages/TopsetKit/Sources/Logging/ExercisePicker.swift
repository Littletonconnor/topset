import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Add exercise: recent exercises first, then the whole catalog, searchable
/// by name or alias ("rdl", "bench"). Tapping one adds it and closes.
struct ExercisePicker: View {
    let onPick: (CatalogExercise) -> Void

    @Environment(\.dismiss) private var dismiss
    @Query(ExerciseStatsQuery.recent()) private var recent: [ExerciseStats]
    @State private var query = ""

    /// Logging is weight and reps for now, so timed and distance work waits.
    private static let loggable: [CatalogExercise] = {
        let kinds: Set<Tracking> = [.weightReps, .reps, .assistedReps]
        return Catalog.all.filter { kinds.contains($0.tracking) }
    }()

    var body: some View {
        NavigationStack {
            List {
                if query.isEmpty, !recentExercises.isEmpty {
                    Section(label: "Recent") {
                        ForEach(recentExercises) { row($0) }
                    }
                }
                Section(query.isEmpty ? "All exercises" : "Results") {
                    ForEach(Catalog.search(query, in: Self.loggable)) { row($0) }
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
