import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Add exercise: recent exercises first, then the lifter's own, then the
/// whole catalog, searchable by name or alias ("rdl", "bench"). Muscle chips
/// narrow every list to a body part; a search covers everything. Tapping one
/// adds it and closes; New exercise makes one the catalog lacks.
struct ExercisePicker: View {
    let onPick: (CatalogExercise) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.practice) private var practice
    @Query(ExerciseStatsQuery.recent()) private var recent: [ExerciseStats]
    @State private var query = ""
    @State private var creating = false
    /// The muscle chip above the list; All shows every exercise.
    @State private var muscle = MuscleFilter.all
    /// Matches for the query, worked out once per keystroke rather than in `body`.
    @State private var results: [CatalogExercise] = []
    /// The search found no lift because it names cardio.
    @State private var namesCardio = false
    /// The lifter's own exercises.
    private let custom: [CatalogExercise]
    /// Everything a search reads: the lifter's own first, then the catalog.
    private let searchable: [CatalogExercise]

    /// Lifts, holds, carries and assisted lifts. Cardio is tracked on its own, never in a workout.
    private static let loggable = Catalog.lifts

    init(onPick: @escaping (CatalogExercise) -> Void) {
        self.onPick = onPick
        let own = Catalog.customExercises
        custom = own
        searchable = own + Self.loggable
    }

    var body: some View {
        NavigationStack {
            exerciseList
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(Palette.bg)
                .searchable(text: $query, prompt: "Search exercises")
                .safeAreaBar(edge: .top) {
                    // A search covers the whole catalog, so the chips step aside while typing.
                    if query.isEmpty { FilterChips(MuscleFilter.allCases, selection: $muscle) { $0.title } }
                }
                .navigationTitle("Add exercise")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                    // Search sits at the bottom, under the thumb, as in iOS 26's own apps.
                    DefaultToolbarItem(kind: .search, placement: .bottomBar)
                }
                .onChange(of: query) { _, typed in
                    results = Catalog.search(typed, in: searchable)
                    namesCardio = results.isEmpty && Catalog.namesCardio(typed)
                }
                .sheet(isPresented: $creating) {
                    NewExerciseSheet(name: query) { exercise in
                        onPick(exercise)
                        dismiss()
                    }
                }
        }
    }

    private var exerciseList: some View {
        // Each list is filtered once per pass and each chip's catalog once
        // per launch, so a chip tap stays inside a frame. A search ignores
        // the chip, so it never comes back empty for a filter left on.
        let recentShown = query.isEmpty ? shown(recentExercises) : []
        let customShown = query.isEmpty ? shown(custom) : []
        return List {
            if query.isEmpty {
                SceneSection(
                    SceneCard(
                        muscle.liftID, title: Text("^[\(muscle.catalog.count) exercise](inflect: true)"),
                        detail: Text("Search, or pick a muscle."), size: .strip))
            }
            if !recentShown.isEmpty {
                Section(label: "Recent") {
                    ForEach(recentShown) { row($0) }
                }
            }
            if !customShown.isEmpty {
                Section(label: "Your exercises") {
                    ForEach(customShown) { row($0) }
                }
            }
            Section(query.isEmpty ? "All exercises" : "Results") {
                ForEach(query.isEmpty ? muscle.catalog : results) { row($0) }
            }
            Section {
                Button("New exercise", systemImage: "plus") { creating = true }
                    .disabled(practice != nil)
                    .listRowBackground(Palette.surface1)
            } footer: {
                Text(namesCardio ? CardioPlace.note : "Can't find it? Make your own.")
            }
        }
    }

    private func shown(_ exercises: [CatalogExercise]) -> [CatalogExercise] {
        exercises.filter { muscle.includes($0.primaryMuscles) }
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

    /// "Core · Bodyweight", led by the type in bold when it isn't weight and
    /// reps: "Hold · Core · Bodyweight".
    static func detail(_ exercise: CatalogExercise) -> Text {
        guard let type = exercise.typeLabel else { return Text(exercise.detail) }
        let rest = exercise.detail.isEmpty ? "" : " · \(exercise.detail)"
        return Text("\(Text(type).foregroundStyle(Palette.ink).fontWeight(.semibold))\(rest)")
    }
}
