import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Add exercises to a day (several at once) or pick one to swap in. Recent
/// exercises and close matches come first; everything in the lifter's gym is
/// searchable by name or alias.
struct ExerciseChooser: View {
    enum Mode {
        case add
        case swap(replacing: Prescription)
    }

    let mode: Mode
    let suggestions: [CatalogExercise]
    let onPick: ([CatalogExercise]) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(ExerciseStatsQuery.recent(limit: 200)) private var stats: [ExerciseStats]
    @State private var query = ""
    @State private var picked: [CatalogExercise] = []
    @State private var creating = false
    /// The muscle chip under the title; All shows every exercise.
    @State private var muscle = MuscleFilter.all
    /// The lifter's own exercises, re-read when one is made here.
    @State private var custom = Catalog.customExercises

    /// What the lifter's gym has, read as the sheet opens.
    @State private var gym = GymLifts()

    var body: some View {
        NavigationStack {
            exerciseList
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(Palette.bg)
                .searchable(text: $query, prompt: "Search exercises")
                .navigationTitle(isAdding ? "Add exercise" : "Swap exercise")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                    // Search sits at the bottom, under the thumb, as in iOS 26's own apps.
                    DefaultToolbarItem(kind: .search, placement: .bottomBar)
                }
                .safeAreaBar(edge: .top) {
                    // A search covers every muscle, so the chips step aside while typing.
                    if query.isEmpty { FilterChips(MuscleFilter.allCases, selection: $muscle) { $0.title } }
                }
                .safeAreaBar(edge: .bottom) {
                    if isAdding, !picked.isEmpty {
                        PrimaryButton(
                            picked.count == 1 ? "Add 1 exercise" : "Add \(picked.count) exercises", detail: nil
                        ) {
                            onPick(picked)
                            dismiss()
                        }
                        .padding(.horizontal, Space.s4)
                        .padding(.bottom, Space.s2)
                    }
                }
                .onAppear { gym = Profile(context: context).gymLifts }
                .cue(.selection, trigger: picked.count)
                .sheet(isPresented: $creating) {
                    CustomExerciseSheet(name: query) { exercise in
                        custom = Catalog.customExercises
                        pick(exercise)
                    }
                }
        }
        .interactiveDismissDisabled(!picked.isEmpty)
    }

    private var exerciseList: some View {
        // Each list is filtered once per pass; each chip's lifts are
        // filtered once per gym (RFC 0008: a chip tap stays under 8 ms).
        // Search results ignore the chip, so a search never comes back empty
        // because of a filter the lifter forgot.
        let suggested = query.isEmpty ? shown(suggestions) : []
        let recentShown = query.isEmpty ? shown(recent) : []
        let customShown = query.isEmpty ? shown(custom) : []
        let offered = gym.list(muscle)
        let results = query.isEmpty ? GymLifts.Found() : gym.search(query, own: custom)
        return List {
            if case .swap(let replacing) = mode, query.isEmpty {
                SceneSection(
                    SceneCard(
                        replacing.exerciseID, title: Text(verbatim: Catalog.name(replacing.exerciseID)),
                        detail: Text(verbatim: PlanText.line(replacing)), size: .strip))
            } else if query.isEmpty {
                SceneSection(
                    SceneCard(
                        muscle.liftID, title: Text("^[\(offered.count) exercise](inflect: true)"),
                        detail: Text("Search, or pick a muscle."), size: .strip))
            }
            if !suggested.isEmpty {
                Section(label: "Works the same muscles") { ForEach(suggested) { row($0) } }
            }
            if !recentShown.isEmpty {
                Section(label: "Recent") { ForEach(recentShown) { row($0) } }
            }
            if !customShown.isEmpty {
                Section(label: "Your exercises") { ForEach(customShown) { row($0) } }
            }
            Section(query.isEmpty ? "All exercises" : "Results") {
                ForEach(query.isEmpty ? offered : results.lifts) { row($0) }
            }
            if !results.removed.isEmpty {
                Section(label: "Removed from your gym") {
                    ForEach(results.removed) { lift in
                        RemovedLiftRow(lift.id, name: lift.name, detail: lift.detail) {
                            gym = Profile(context: context).addBack(lift.id)
                        }
                    }
                }
            }
            Section {
                Button("New exercise", systemImage: "plus") { creating = true }
                    .listRowBackground(Palette.surface1)
            } footer: {
                Text(namesCardio(results) ? CardioPlace.note : "Can't find it? Make your own.")
            }
        }
    }

    /// Picks an exercise made in the New exercise sheet: added to the
    /// selection, or swapped in at once.
    private func pick(_ exercise: CatalogExercise) {
        if isAdding {
            picked.append(exercise)
        } else {
            onPick([exercise])
            dismiss()
        }
    }

    /// The exercises the muscle chip lets through.
    private func shown(_ exercises: [CatalogExercise]) -> [CatalogExercise] {
        exercises.filter { muscle.includes($0.primaryMuscles) }
    }

    private var isAdding: Bool {
        if case .add = mode { true } else { false }
    }

    private var lastByID: [String: ExerciseStats] {
        Dictionary(stats.map { ($0.exerciseID, $0) }, uniquingKeysWith: { first, _ in first })
    }

    private var recent: [CatalogExercise] {
        stats.prefix(8).map(\.exerciseID).filter(gym.has).compactMap(Catalog.exercise)
    }

    private func row(_ exercise: CatalogExercise) -> some View {
        let chosen = picked.contains(exercise)
        return Button {
            if isAdding {
                if chosen { picked.removeAll { $0 == exercise } } else { picked.append(exercise) }
            } else {
                onPick([exercise])
                dismiss()
            }
        } label: {
            HStack(spacing: Space.s3) {
                ExerciseIcon(exercise.id, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(exercise.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    detail(exercise).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                Spacer(minLength: 0)
                if chosen {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.accentText)
                }
            }
        }
        .listRowBackground(Palette.surface1)
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }
}

extension ExerciseChooser {
    /// The search found no lift because it names cardio.
    private func namesCardio(_ results: GymLifts.Found) -> Bool {
        !query.isEmpty && results.lifts.isEmpty && Catalog.namesCardio(query)
    }

    /// "Chest · Barbell · 185 × 8, 8, 8", or "Never done"; a hold, carry,
    /// cardio or assisted exercise leads with its kind in bold. Blue is kept
    /// for what can be tapped.
    private func detail(_ exercise: CatalogExercise) -> Text {
        let last = lastByID[exercise.id].flatMap { exercise.lastTimeText($0.lastSets) } ?? "Never done"
        let rest = [exercise.detail, last].filter { !$0.isEmpty }.joined(separator: " · ")
        guard let type = exercise.typeLabel else { return Text(verbatim: rest) }
        return Text("\(Text(type).foregroundStyle(Palette.ink).fontWeight(.semibold)) · \(rest)")
    }
}
