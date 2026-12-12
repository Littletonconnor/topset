import DesignSystem
import Store
import SwiftUI
import Training

/// Swap an exercise for today: lifts that work the same muscle first, then
/// the whole catalog by search. Logged sets stay with the old lift.
struct SwapSheet: View {
    let exercise: WorkoutExercise
    let onPick: (CatalogExercise) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    /// Worked out once when the sheet opens and once per change to the
    /// search, not on every redraw.
    @State private var alternatives: [CatalogExercise] = []
    @State private var results: [CatalogExercise] = []

    var body: some View {
        NavigationStack {
            List {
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
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search exercises")
            .onAppear { alternatives = Catalog.alternatives(to: exercise.exerciseID) }
            .onChange(of: query) { _, text in
                results = Self.results(text, excluding: exercise.exerciseID)
            }
            .navigationTitle(Text("Swap \(exercise.name)"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", systemImage: "xmark") { dismiss() }
                }
            }
        }
    }

    /// Says what happens to the sets, so a swap mid-exercise is no surprise.
    private var footer: String {
        let logged = exercise.sets.count(where: \.isLogged)
        guard logged > 0 else { return String(localized: "Today only. Your program stays the same.") }
        guard logged != 1 else {
            return String(localized: "Today only. Your logged set stays under \(exercise.name); the sets left move.")
        }
        return String(
            localized: "Today only. Your \(logged) logged sets stay under \(exercise.name); the sets left move.")
    }

    private func row(_ choice: CatalogExercise) -> some View {
        Button {
            onPick(choice)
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
    /// Catalog lifts matching the search, without the lift being swapped out.
    static func results(_ query: String, excluding id: String) -> [CatalogExercise] {
        query.isEmpty ? [] : Catalog.search(query).filter { $0.id != id }
    }
}
