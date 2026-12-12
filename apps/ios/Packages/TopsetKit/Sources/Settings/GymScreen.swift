import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// One gym: its name, bar, plates, dumbbells, machine steps and equipment,
/// as plain grouped rows. Numbers are typed, not stepped. Changes save as
/// they are made.
struct GymScreen: View {
    @Bindable var gym: Gym
    let athlete: Athlete

    @Environment(\.modelContext) private var context

    static let bars: [Double] = [45, 35, 33, 25, 15]
    static let plates: [Double] = [45, 35, 25, 10, 5, 2.5, 1.25]

    var body: some View {
        Form {
            Section {
                TextField("Name", text: $gym.name)
                if !gym.isDefault {
                    Button("Make this the default gym") { Profile(context: context).makeDefault(gym, for: athlete) }
                }
            }
            Section(label: "Barbell") {
                Picker("Bar", selection: $gym.barLb) {
                    ForEach(Self.bars, id: \.self) { Text(verbatim: "\(poundsText($0)) lb").tag($0) }
                }
                .tint(Palette.ink2)
            }
            platesSection
            Section(label: "Dumbbells") {
                NumberField("Lightest", value: $gym.dumbbellMinLb, in: 1...250)
                NumberField("Heaviest", value: $gym.dumbbellMaxLb, in: 1...250)
                Picker("Steps", selection: $gym.dumbbellStepLb) {
                    ForEach([2.5, 5.0, 10.0], id: \.self) { Text(verbatim: "\(poundsText($0)) lb").tag($0) }
                }
                .tint(Palette.ink2)
            }
            machinesSection
            equipmentSection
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
        .onChange(of: gym.barLb) { save() }
        .onChange(of: gym.platesLb) { save() }
        .onChange(of: gym.dumbbellMinLb) { save() }
        .onChange(of: gym.dumbbellMaxLb) { save() }
        .onChange(of: gym.dumbbellStepLb) { save() }
        .onChange(of: gym.machineStepLb) { save() }
    }

    /// Every plate size as a row; a check marks the ones you own in pairs.
    private var platesSection: some View {
        Section {
            CheckRows(Self.plates, selected: plates) { "\(poundsText($0)) lb" }
        } header: {
            SectionLabel("Plates")
        } footer: {
            Text("Plates you own in pairs. Used for plate math and for rounding suggested weights.")
        }
    }

    /// The gym's plates, heaviest first.
    private var plates: Binding<[Double]> {
        Binding(get: { Self.plates.filter { gym.platesLb.contains($0) } }, set: { gym.platesLb = $0 })
    }

    private var machinesSection: some View {
        Section {
            Picker("Smallest jump", selection: $gym.machineStepLb) {
                ForEach([2.5, 5.0, 10.0, 15.0, 20.0], id: \.self) { Text(verbatim: "\(poundsText($0)) lb").tag($0) }
            }
            .tint(Palette.ink2)
        } header: {
            SectionLabel("Machines and cables")
        }
    }

    private var equipmentSection: some View {
        Section(label: "Equipment") {
            ForEach(GymEquipment.allCases, id: \.self) { item in
                Toggle(item.title, isOn: has(item))
            }
        }
    }

    private func has(_ item: GymEquipment) -> Binding<Bool> {
        Binding(
            get: { gym.equipment.contains(item) },
            set: { on in
                if on { gym.equipment.insert(item) } else { gym.equipment.remove(item) }
                save()
            }
        )
    }

    private func save() {
        Profile(context: context).save()
    }

    /// "45 lb bar · dumbbells 5–100 lb".
    static func summary(_ gym: Gym) -> String {
        "\(poundsText(gym.barLb)) lb bar · dumbbells \(poundsText(gym.dumbbellMinLb))–\(poundsText(gym.dumbbellMaxLb)) lb"
    }
}
