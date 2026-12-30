import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Add exercise: recent exercises first, then the lifter's own, then every
/// one in their gym, searchable by name or alias ("rdl", "bench"). Muscle chips
/// narrow every list to a body part; a search covers all of them. Tapping one
/// adds it and closes; New exercise makes one the catalog lacks.
struct ExercisePicker: View {
    let onPick: (CatalogExercise) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.practice) private var practice
    @Environment(\.modelContext) private var context
    @Query(ExerciseStatsQuery.recent()) private var recent: [ExerciseStats]
    @State private var query = ""
    @State private var isSearching: Bool
    @State private var creating = false
    /// The muscle chip above the list; All shows every exercise.
    @State private var muscle = MuscleFilter.all
    /// Matches for the query, worked out once per keystroke rather than in `body`.
    @State private var results = GymLifts.Found()
    /// What the lifter's gym has, read as the sheet opens.
    @State private var gym = GymLifts()
    /// The search found no lift because it names cardio.
    @State private var namesCardio = false
    /// The lifter's own exercises.
    private let custom: [CatalogExercise]

    /// - Parameter searching: opens with the keyboard up.
    init(searching: Bool = false, onPick: @escaping (CatalogExercise) -> Void) {
        self.onPick = onPick
        _isSearching = State(initialValue: searching)
        custom = Catalog.customExercises
    }

    var body: some View {
        NavigationStack {
            exerciseList
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(Palette.bg)
                .searchable(text: $query, isPresented: $isSearching, prompt: "Search exercises")
                .safeAreaBar(edge: .top) {
                    // A search covers every muscle, so the chips step aside while typing.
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
                .onAppear { gym = Profile(context: context).gymLifts }
                .onChange(of: query) { _, typed in search(typed) }
                .sheet(isPresented: $creating) {
                    NewExerciseSheet(name: query) { exercise in
                        onPick(exercise)
                        dismiss()
                    }
                }
        }
    }

    private var exerciseList: some View {
        // Each list is filtered once per pass and each chip's lifts once
        // per gym, so a chip tap stays inside a frame. A search ignores
        // the chip, so it never comes back empty for a filter left on.
        let offered = gym.list(muscle)
        let recentShown = query.isEmpty ? shown(recentExercises) : []
        let customShown = query.isEmpty ? shown(custom) : []
        return List {
            if query.isEmpty {
                SceneSection(
                    SceneCard(
                        muscle.liftID, title: Text("^[\(offered.count) exercise](inflect: true)"),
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
                ForEach(query.isEmpty ? offered : results.lifts) { row($0) }
            }
            if !results.removed.isEmpty, !query.isEmpty {
                Section(label: "Removed from My gym") {
                    ForEach(results.removed) { lift in
                        RemovedLiftRow(lift.id, name: lift.name, detail: lift.detail) { addBack(lift) }
                    }
                }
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

    private func search(_ typed: String) {
        results = gym.search(typed, own: custom)
        namesCardio = results.lifts.isEmpty && Catalog.namesCardio(typed)
    }

    private func addBack(_ exercise: CatalogExercise) {
        gym = Profile(context: context).addBack(exercise.id)
        search(query)
    }

    private func shown(_ exercises: [CatalogExercise]) -> [CatalogExercise] {
        exercises.filter { muscle.includes($0.primaryMuscles) }
    }

    private var recentExercises: [CatalogExercise] {
        recent.map(\.exerciseID).filter(gym.has).compactMap(Catalog.exercise)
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
