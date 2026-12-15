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
    /// Matches for the query, worked out once per keystroke rather than in `body`.
    @State private var results: [CatalogExercise] = []
    /// The lifter's own exercises.
    private let custom: [CatalogExercise]
    /// Everything a search reads: the lifter's own first, then the catalog.
    private let searchable: [CatalogExercise]

    /// Every exercise: lifts, holds, carries, cardio and assisted lifts.
    private static let loggable = Catalog.all

    init(onPick: @escaping (CatalogExercise) -> Void) {
        self.onPick = onPick
        let own = Catalog.customExercises
        custom = own
        searchable = own + Self.loggable
    }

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
                    ForEach(query.isEmpty ? Self.loggable : results) { row($0) }
                }
                Section {
                    Button("New exercise", glyph: "plus") { creating = true }
                        .listRowBackground(Palette.surface1)
                } footer: {
                    Text("Can't find it? Make your own.")
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .searchable(text: $query, prompt: "Search exercises")
            .navigationTitle("Add exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", glyph: "xmark") { dismiss() }
                }
                // Search sits at the bottom, under the thumb, as in iOS 26's own apps.
                DefaultToolbarItem(kind: .search, placement: .bottomBar)
            }
            .onChange(of: query) { _, typed in results = Catalog.search(typed, in: searchable) }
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
                    Self.detail(exercise).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
        }
        .listRowBackground(Palette.surface1)
    }

    /// "Core · Bodyweight", led by the type in blue when it isn't weight and
    /// reps: "Hold · Core · Bodyweight".
    static func detail(_ exercise: CatalogExercise) -> Text {
        guard let type = exercise.typeLabel else { return Text(exercise.detail) }
        let rest = exercise.detail.isEmpty ? "" : " · \(exercise.detail)"
        return Text("\(Text(type).foregroundStyle(Palette.accentText).fontWeight(.semibold))\(rest)")
    }
}
