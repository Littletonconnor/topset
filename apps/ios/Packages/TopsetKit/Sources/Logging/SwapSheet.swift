import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Swap an exercise: lifts that keep the stimulus first (same muscle and
/// movement, done before, in this gym, clear of the lifter's limits), then
/// the whole catalog by search. Logged sets stay with the old lift. A lift from the
/// running program can swap for today only or from now on.
struct SwapSheet: View {
    let exercise: WorkoutExercise
    /// The program day, when the lift fills one of its slots.
    let plan: WorkoutPlan?
    let onPick: (CatalogExercise, _ fromNowOn: Bool) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var fromNowOn = false
    @State private var query = ""
    /// Worked out once when the sheet opens and once per change to the
    /// search, not on every redraw.
    @State private var alternatives: [CatalogExercise] = []
    @State private var results: [CatalogExercise] = []

    var body: some View {
        NavigationStack {
            List {
                if query.isEmpty {
                    SceneSection(
                        SceneCard(
                            exercise.exerciseID, title: Text(verbatim: exercise.name),
                            detail: Text("Swap it for a lift that works the same muscles."), size: .strip))
                }
                scopeSection
                if query.isEmpty {
                    Section {
                        ForEach(alternatives) { row($0) }
                    } header: {
                        SectionLabel("Same muscles")
                    } footer: {
                        Text(footer).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                } else {
                    Section {
                        ForEach(results) { row($0) }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .searchable(text: $query, prompt: "Search exercises")
            .onAppear { alternatives = Catalog.alternatives(to: exercise.exerciseID, fit: .lifter(in: context)) }
            .onChange(of: query) { _, text in
                results = Self.results(text, excluding: exercise.exerciseID)
            }
            .navigationTitle(Text("Swap \(exercise.name)"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                // Search sits at the bottom, under the thumb, as in iOS 26's own apps.
                DefaultToolbarItem(kind: .search, placement: .bottomBar)
            }
        }
    }

    /// Says what happens to the sets, so a swap mid-exercise is no surprise.
    /// With a program, the scope is said under the picker instead.
    private var footer: String {
        let logged = exercise.sets.count(where: \.isLogged)
        let sets: String =
            switch logged {
            case 0: plan == nil ? String(localized: "Your program stays the same.") : ""
            case 1: String(localized: "Your logged set stays under \(exercise.name); the sets left move.")
            default: String(localized: "Your \(logged) logged sets stay under \(exercise.name); the sets left move.")
            }
        let scope = plan == nil ? String(localized: "Today only.") : ""
        return [scope, sets].filter { !$0.isEmpty }.joined(separator: " ")
    }

    /// Today only or from now on, for a lift from the running program.
    @ViewBuilder
    private var scopeSection: some View {
        if plan != nil {
            Section {
                Picker("Swap for", selection: $fromNowOn) {
                    Text("Today only").tag(false)
                    Text("From now on").tag(true)
                }
                .pickerStyle(.segmented)
                .practiceSpot(.swapFromNowOn, when: fromNowOn)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            } footer: {
                Text(scopeFooter).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        }
    }

    /// What each scope touches, under the picker.
    private var scopeFooter: String {
        guard let plan else { return "" }
        return fromNowOn
            ? String(localized: "Today and \(plan.fromNowOnInline). Saved as a new version, so you can undo it.")
            : String(localized: "Your program stays the same.")
    }

    private func row(_ choice: CatalogExercise) -> some View {
        Button {
            onPick(choice, plan != nil && fromNowOn)
            dismiss()
        } label: {
            HStack(spacing: Space.s3) {
                ExerciseIcon(choice.id, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(choice.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(choice.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
        }
        .listRowBackground(Palette.surface1)
    }
}

extension SwapSheet {
    /// Lifts matching the search, without the one being swapped out. Cardio
    /// already in a program day can still swap for other cardio.
    static func results(_ query: String, excluding id: String) -> [CatalogExercise] {
        query.isEmpty
            ? []
            : Catalog.search(query).filter {
                $0.id != id && $0.isLift != CardioExercises.isCardio(id)
            }
    }
}
