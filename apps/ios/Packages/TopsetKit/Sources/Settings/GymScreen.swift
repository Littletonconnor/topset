import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// One gym: its name, equipment, bar and plates, and dumbbell range, as
/// plain grouped rows. Numbers are typed, not stepped. Changes save as they
/// are made.
struct GymScreen: View {
    @Bindable var gym: Gym
    let athlete: Athlete

    @Environment(\.modelContext) private var context
    /// The weight steps followed the default gym as the screen opened, so
    /// changing its plates or dumbbells moves them too.
    @State private var stepsFollow = false

    private var unit: WeightUnit { WeightUnit.current }

    var body: some View {
        Form {
            Section {
                LabeledContent("Name") {
                    TextField("Name", text: $gym.name)
                        .multilineTextAlignment(.trailing)
                        .foregroundStyle(Palette.ink2)
                }
            }
            Section(label: "Equipment") {
                ForEach(GymKit.allCases, id: \.self) { kit in
                    Toggle(kit.title, isOn: has(kit))
                }
                NavigationLink {
                    GymEquipmentScreen(gym: gym)
                } label: {
                    LabeledContent("All equipment", value: Self.equipmentSummary(gym))
                }
            }
            barbellSection
            Section(label: "Dumbbells") {
                NumberField(
                    "Lightest", value: $gym.dumbbellMinLb, unit: WeightUnit.current.symbol,
                    scale: WeightUnit.current.fromPounds(1), in: 1...250)
                NumberField(
                    "Heaviest", value: $gym.dumbbellMaxLb, unit: WeightUnit.current.symbol,
                    scale: WeightUnit.current.fromPounds(1), in: 1...250)
                Picker("Steps", selection: $gym.dumbbellStepLb) {
                    ForEach(unit.dumbbellSteps, id: \.self) { Text(verbatim: loadLabel($0)).tag($0) }
                }
                .tint(Palette.ink2)
            }
            defaultSection
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle(gym.name)
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear {
            gym.name = String(gym.name.trimmingCharacters(in: .whitespaces).prefix(40))
            gym.dumbbellMinLb = min(max(1, gym.dumbbellMinLb), 250)
            gym.dumbbellMaxLb = min(max(gym.dumbbellMinLb, gym.dumbbellMaxLb), 250)
            if gym.name.isEmpty { gym.name = GymType.home.title }
            Profile(context: context).save()
        }
        .onAppear { stepsFollow = Profile(context: context).stepsFollowGym(athlete) }
        .onChange(of: gym.barLb) { save() }
        .onChange(of: gym.platesLb) { save() }
        .onChange(of: gym.dumbbellMinLb) { save() }
        .onChange(of: gym.dumbbellMaxLb) { save() }
        .onChange(of: gym.dumbbellStepLb) { save() }
    }

    /// The bar, and the plates owned in pairs as a strip of sizes to tap.
    private var barbellSection: some View {
        Section {
            Picker("Bar", selection: $gym.barLb) {
                ForEach(unit.bars, id: \.self) { Text(verbatim: loadLabel($0)).tag($0) }
            }
            .tint(Palette.ink2)
            VStack(alignment: .leading, spacing: 10) {
                Text("Plates").foregroundStyle(Palette.ink)
                ToggleStrip(
                    items: unit.plates, selected: unit.plates.filter { gym.platesLb.contains($0) },
                    letter: { loadText($0) }, name: { String(localized: "\(loadLabel($0)) plates") }
                ) { plates in
                    // Sizes the strip doesn't show stay as they were.
                    let unshown = gym.platesLb.filter { !unit.plates.contains($0) }
                    gym.platesLb = (plates + unshown).sorted(by: >)
                }
            }
            .padding(.vertical, Space.s1)
        } header: {
            SectionLabel("Barbell")
        }
    }

    /// Make this the default, or a note once it is.
    @ViewBuilder
    private var defaultSection: some View {
        Section {
            if gym.isDefault {
                Label("This is the default gym", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(Palette.ink2)
            } else {
                Button("Make this the default gym") {
                    Profile(context: context).makeDefault(gym, for: athlete)
                    save()
                }
                .fontWeight(.semibold)
                .foregroundStyle(Palette.accentText)
            }
        }
    }

    private func has(_ kit: GymKit) -> Binding<Bool> {
        Binding(
            get: { kit.isOn(in: gym.equipment) },
            set: { on in
                gym.equipment = kit.set(on, in: gym.equipment)
                save()
            }
        )
    }

    private func save() {
        let profile = Profile(context: context)
        if stepsFollow, gym.isDefault { profile.useGymSteps(for: athlete) }
        profile.save()
    }

    /// "118 of 145", and what the lifter added: "118 of 145 + 2 of your own".
    static func equipmentSummary(_ gym: Gym) -> String {
        let listed = String(localized: "\(EquipmentList.owned(in: gym.kit)) of \(EquipmentList.count)")
        let own = gym.ownEquipment.count
        return own == 0 ? listed : String(localized: "\(listed) + \(own) of your own")
    }

    /// "Commercial · up to 100 lb dumbbells".
    static func summary(_ gym: Gym) -> String {
        String(localized: "\(gym.kind.shortTitle) · up to \(loadLabel(gym.dumbbellMaxLb)) dumbbells")
    }
}
