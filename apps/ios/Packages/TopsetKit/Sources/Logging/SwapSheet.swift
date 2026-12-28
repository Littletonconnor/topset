import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Swap an exercise: lifts that keep the stimulus first (same muscle and
/// movement, done before, in this gym, clear of the lifter's limits), then
/// the whole catalog by search. Logged sets stay with the old lift. For a lift from the
/// running program, the pick asks whether it is for today or from now on.
struct SwapSheet: View {
    let exercise: WorkoutExercise
    /// The program day, when the lift fills one of its slots.
    let plan: WorkoutPlan?
    let onPick: (CatalogExercise, HowLong) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    /// The pick, until the lifter says how long it stays.
    @State private var picked: CatalogExercise?
    @State private var asksHowLong = false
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
            .asksHowLong(isPresented: $asksHowLong, in: .workout) { howLong in
                if let picked { finish(picked, howLong) }
            }
        }
    }

    /// Says what happens to the sets, so a swap mid-exercise is no surprise.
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

    private func row(_ choice: CatalogExercise) -> some View {
        Button {
            guard plan == nil else {
                picked = choice
                asksHowLong = true
                return
            }
            finish(choice, .once)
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

    private func finish(_ choice: CatalogExercise, _ howLong: HowLong) {
        onPick(choice, howLong)
        dismiss()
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
