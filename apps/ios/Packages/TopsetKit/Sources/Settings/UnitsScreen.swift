import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// You › Units and equipment: pounds or kilograms, and the gyms suggested
/// weights snap to.
struct UnitsScreen: View {
    let athlete: Athlete

    @Environment(\.modelContext) private var context
    /// The athlete's gyms, oldest first, ordered by the database rather than on each render.
    @Query(sort: \Gym.createdAt) private var gyms: [Gym]
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var naming = false
    @State private var newName = ""

    var body: some View {
        Form {
            Section {
                if !typeSize.isAccessibilitySize { bar }
                Picker("Units", selection: units) {
                    ForEach(WeightUnit.allCases, id: \.self) { Text(Self.title($0)).tag($0) }
                }
                .pickerStyle(.menu)
                .tint(Palette.accentText)
            }
            gymsSection
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Units and equipment")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Add a gym", isPresented: $naming) {
            TextField("Name", text: $newName)
            Button("Cancel", role: .cancel) {}
            Button("Add") {
                let name = newName.trimmingCharacters(in: .whitespaces)
                Profile(context: context).addGym(
                    named: name.isEmpty ? GymType.home.title : name, kind: .commercial, for: athlete)
            }
        } message: {
            Text("It starts with all equipment on. Open it to turn off what it doesn't have.")
        }
    }

    /// The bar in the unit picked, with the plates that unit's gyms have:
    /// changing it swaps them.
    private var bar: some View {
        let metric = units.wrappedValue == .kilograms
        return WeightBar(
            plates: (metric ? [20, 10, 5] : [45, 25, 10]).map { WeightPlate($0, metric: metric) }, leading: Space.s5
        )
        .frame(height: 148)
        .listRowInsets(EdgeInsets())
        .listRowSeparator(.hidden)
    }

    /// The lifter's unit; choosing one converts their gyms and steps at once.
    private var units: Binding<WeightUnit> {
        Binding(
            get: { athlete.preferences?.units ?? .pounds },
            set: { unit in Profile(context: context).setUnits(unit, for: athlete) }
        )
    }

    /// "Pounds", "Kilograms".
    static func title(_ unit: WeightUnit) -> LocalizedStringKey {
        switch unit {
        case .pounds: "Pounds"
        case .kilograms: "Kilograms"
        }
    }

    private var gymsSection: some View {
        Section {
            ForEach(gyms) { gym in
                NavigationLink {
                    GymScreen(gym: gym, athlete: athlete)
                } label: {
                    LabeledContent {
                        if gym.isDefault { Badge(verbatim: String(localized: "Default")) }
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: gym.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                            Text(verbatim: GymScreen.summary(gym)).font(.topsetFootnote).foregroundStyle(
                                Palette.ink2)
                        }
                    }
                }
                .contextMenu {
                    if !gym.isDefault {
                        Button("Make default", systemImage: "star") {
                            Profile(context: context).makeDefault(gym, for: athlete)
                        }
                    }
                    if gyms.count > 1 {
                        Button("Remove", systemImage: "trash", role: .destructive) {
                            Profile(context: context).remove(gym, from: athlete)
                        }
                    }
                }
            }
            Button {
                newName = ""
                naming = true
            } label: {
                HStack(spacing: Space.s3) {
                    RowIcon("plus")
                    Text("Add a gym").fontWeight(.semibold).foregroundStyle(.tint)
                }
            }
        } header: {
            SectionLabel("Gyms")
        }
    }
}
