import DesignSystem
import Store
import SwiftData
import SwiftUI

/// My gym › Chest: every exercise for a muscle, with a check on the ones the
/// lifter keeps.
struct GymMuscleScreen: View {
    let gym: Gym
    let muscle: MuscleFilter

    @Environment(\.modelContext) private var context
    /// What the gym has. Kept here so a tap redraws without reading the gym's list again.
    @State private var lifts: GymLifts
    @State private var query = ""
    /// The muscle's lifts the search leaves, worked out once per keystroke.
    @State private var found: [CatalogExercise]

    init(gym: Gym, muscle: MuscleFilter) {
        self.gym = gym
        self.muscle = muscle
        _lifts = State(initialValue: gym.lifts)
        _found = State(initialValue: muscle.catalog)
    }

    var body: some View {
        List {
            if query.isEmpty {
                SceneSection(
                    SceneCard(
                        muscle.liftID, title: title, detail: Text("Tap one to remove it or add it back."),
                        size: .strip))
            }
            GymLiftsSection(found, lifts: lifts, isSearch: !query.isEmpty) { save($0) }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .searchable(text: $query, prompt: "Search exercises")
        .onChange(of: query) { _, typed in
            found = typed.isEmpty ? muscle.catalog : Catalog.search(typed, in: muscle.catalog)
        }
        .navigationTitle(Text(verbatim: muscle.title))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // A search has its own, for what it found.
            if query.isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    GymLiftsSection.allButton(muscle.catalog, lifts: lifts) { save($0) }
                }
            }
        }
        .cue(.selection, trigger: lifts)
    }

    /// "153 exercises", or "150 of 153 exercises" once some are out.
    private var title: Text {
        let all = muscle.catalog.count
        let kept = lifts.list(muscle).count
        return kept == all
            ? Text("^[\(all) exercise](inflect: true)") : Text("\(kept) of ^[\(all) exercise](inflect: true)")
    }

    private func save(_ changed: GymLifts) {
        lifts = changed
        gym.lifts = changed
        Profile(context: context).save()
    }
}
