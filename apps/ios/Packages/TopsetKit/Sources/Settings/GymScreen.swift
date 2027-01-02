import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// You › My gym: the lifter's own kit standing in a row, the exercises it gives them by muscle, then what their weights
/// load on. A search takes any exercise out or adds it back. Changes save as they are made.
struct GymScreen: View {
    @Bindable var gym: Gym
    let athlete: Athlete

    @Environment(\.modelContext) private var context
    @Environment(\.skyTime) private var skyTime
    @State private var isSearching = false
    @State private var query = ""
    /// Matches in the whole catalog, worked out once per keystroke.
    @State private var results: [CatalogExercise] = []

    var body: some View {
        Group {
            if isSearching { search } else { page }
        }
        .onDisappear {
            gym.name = String(gym.name.trimmingCharacters(in: .whitespaces).prefix(40))
            if gym.name.isEmpty { gym.name = Gym.usualName }
            Profile(context: context).save()
        }
    }

    private var page: some View {
        let lifts = gym.lifts
        let light = TrailLight(at: skyTime ?? .now)
        return SkyPage(title: gym.name, light: light, spacing: Space.s5) { place in
            SkyHeader(.kit(.gym(GymPieces.of(gym.kit))), place: place, light: light) {
                SkyWords(
                    eyebrow: gym.name, title: Self.exercises(lifts.list().count),
                    detail: String(localized: "For search, swaps and new programs"))
            } ground: {
                GroundPair(Self.equipmentLine(gym))
            }
        } rest: {
            SearchButton("Search exercises") { isSearching = true }
            muscles(lifts)
            PageRows {
                NavigationLink {
                    GymEquipmentScreen(gym: gym)
                } label: {
                    PageLink { LabeledContent("Equipment", value: Self.equipmentSummary(gym)) }
                }
            }
            weights
            PageRows {
                LabeledContent("Name") {
                    TextField("Name", text: $gym.name)
                        .autocorrectionDisabled()
                        .multilineTextAlignment(.trailing)
                        .foregroundStyle(Palette.ink2)
                }
            }
        }
    }

    /// The system's own search, over what it finds.
    private var search: some View {
        Form {
            if !query.isEmpty { GymLiftsSection(results, lifts: gym.lifts, isSearch: true) { save($0) } }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle(Text(verbatim: gym.name))
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, isPresented: $isSearching, prompt: "Search exercises")
        .onChange(of: query) { _, typed in results = Catalog.search(typed, in: Catalog.lifts) }
        .onDisappear { query = "" }
    }

    private func muscles(_ lifts: GymLifts) -> some View {
        TitledSection("Exercises") {
            PageRows {
                ForEach(MuscleFilter.allCases.filter { $0 != .all }) { muscle in
                    NavigationLink {
                        GymMuscleScreen(gym: gym, muscle: muscle)
                    } label: {
                        PageLink {
                            HStack(spacing: Space.s3) {
                                ExerciseIcon(muscle.liftID, size: 40)
                                LabeledContent(
                                    muscle.title,
                                    value: Self.count(lifts.list(muscle).count, of: muscle.catalog.count))
                            }
                        }
                    }
                }
            }
        }
    }

    private var weights: some View {
        TitledSection("Weights") {
            PageRows {
                PageMenu("Units", value: Self.title(WeightUnit.current), selection: units) {
                    ForEach(WeightUnit.allCases, id: \.self) { Text(verbatim: Self.title($0)).tag($0) }
                }
                NavigationLink {
                    GymBarScreen(gym: gym, athlete: athlete)
                } label: {
                    PageLink { LabeledContent("Bar and plates", value: GymBarScreen.barSummary(gym)) }
                }
                NavigationLink {
                    GymDumbbellsScreen(gym: gym, athlete: athlete)
                } label: {
                    PageLink { LabeledContent("Dumbbells", value: Self.dumbbellsSummary(gym)) }
                }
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

    /// "1,688 exercises".
    static func exercises(_ count: Int) -> String {
        count == 1 ? String(localized: "1 exercise") : String(localized: "\(count.formatted()) exercises")
    }

    /// "All 145 kinds of equipment", what stands in a smaller gym ("Bench, dumbbells and kettlebells"), or how much
    /// it has when none of that does.
    static func equipmentLine(_ gym: Gym) -> String {
        let owned = EquipmentList.owned(in: gym.kit)
        let names = GymPieces.of(gym.kit).compactMap(GymPieces.name)
        if owned < EquipmentList.count, !names.isEmpty {
            let line = names.formatted(.list(type: .and))
            return line.prefix(1).capitalized + line.dropFirst()
        }
        return String(localized: "\(count(owned, of: EquipmentList.count)) kinds of equipment")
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
