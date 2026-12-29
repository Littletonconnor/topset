import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// You › My gym: the exercises the lifter trains with, by muscle, then what
/// their weights load on. A search takes any exercise out or adds it back.
/// Changes save as they are made.
struct GymScreen: View {
    @Bindable var gym: Gym
    let athlete: Athlete

    @Environment(\.modelContext) private var context
    @State private var query = ""
    /// Matches in the whole catalog, worked out once per keystroke.
    @State private var results: [CatalogExercise] = []

    var body: some View {
        let lifts = gym.lifts
        Form {
            if query.isEmpty {
                SceneSection(
                    SceneCard(
                        MuscleFilter.all.liftID, title: Text("^[\(lifts.list().count) exercise](inflect: true)"),
                        detail: Text("Search, swaps and new programs use these.")))
                exercisesSection(lifts)
                equipmentSection
                weightsSection
                nameSection
            } else {
                GymLiftsSection(results, lifts: lifts, isSearch: true) { save($0) }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .searchable(text: $query, prompt: "Search exercises")
        .onChange(of: query) { _, typed in results = Catalog.search(typed, in: Catalog.lifts) }
        .navigationTitle(Text(verbatim: gym.name))
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear {
            gym.name = String(gym.name.trimmingCharacters(in: .whitespaces).prefix(40))
            if gym.name.isEmpty { gym.name = Gym.usualName }
            Profile(context: context).save()
        }
    }

    private func exercisesSection(_ lifts: GymLifts) -> some View {
        Section(label: "Exercises") {
            ForEach(MuscleFilter.allCases.filter { $0 != .all }) { muscle in
                NavigationLink {
                    GymMuscleScreen(gym: gym, muscle: muscle)
                } label: {
                    HStack(spacing: Space.s3) {
                        ExerciseIcon(muscle.liftID, size: 40)
                        LabeledContent(
                            muscle.title, value: Self.count(lifts.list(muscle).count, of: muscle.catalog.count))
                    }
                }
            }
        }
    }

    private var equipmentSection: some View {
        Section {
            NavigationLink {
                GymEquipmentScreen(gym: gym)
            } label: {
                LabeledContent("Equipment", value: Self.equipmentSummary(gym))
            }
        }
    }

    private var weightsSection: some View {
        Section(label: "Weights") {
            Picker("Units", selection: units) {
                ForEach(WeightUnit.allCases, id: \.self) { Text(verbatim: Self.title($0)).tag($0) }
            }
            // The list's own style: a tap anywhere on the row opens it, not only one on the value.
            .tint(Palette.accentText)
            NavigationLink {
                GymBarScreen(gym: gym, athlete: athlete)
            } label: {
                LabeledContent("Bar and plates", value: String(localized: "\(loadLabel(gym.barLb)) bar"))
            }
            NavigationLink {
                GymDumbbellsScreen(gym: gym, athlete: athlete)
            } label: {
                LabeledContent("Dumbbells", value: Self.dumbbellsSummary(gym))
            }
        }
    }

    private var nameSection: some View {
        Section {
            LabeledContent("Name") {
                TextField("Name", text: $gym.name)
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(Palette.ink2)
            }
        }
    }

    /// The lifter's unit; choosing one converts their gym and steps at once.
    private var units: Binding<WeightUnit> {
        Binding(
            get: { athlete.preferences?.units ?? .pounds },
            set: { unit in Profile(context: context).setUnits(unit, for: athlete) }
        )
    }

    private func save(_ lifts: GymLifts) {
        gym.lifts = lifts
        Profile(context: context).save()
    }

    // MARK: Words

    /// "Pounds", "Kilograms".
    static func title(_ unit: WeightUnit) -> String {
        switch unit {
        case .pounds: String(localized: "Pounds")
        case .kilograms: String(localized: "Kilograms")
        }
    }

    /// "All 153", or "145 of 153" once some are out.
    static func count(_ kept: Int, of all: Int) -> String {
        kept == all ? String(localized: "All \(all)") : String(localized: "\(kept) of \(all)")
    }

    /// "All 145", or "118 of 145 + 2 of your own" with what the lifter turned off and added.
    static func equipmentSummary(_ gym: Gym) -> String {
        let listed = count(EquipmentList.owned(in: gym.kit), of: EquipmentList.count)
        let own = gym.ownEquipment.count
        return own == 0 ? listed : String(localized: "\(listed) + \(own) of your own")
    }

    /// "5–100 lb".
    static func dumbbellsSummary(_ gym: Gym) -> String {
        let range = gym.input.dumbbells
        return "\(loadText(range.minLb))–\(loadLabel(range.maxLb))"
    }
}
