import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// One gym: its name, equipment, bar, plates, dumbbells and machine steps.
/// Changes save as they are made.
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
            Section {
                Picker("Bar", selection: $gym.barLb) {
                    ForEach(Self.bars, id: \.self) { Text(verbatim: "\(poundsText($0)) lb").tag($0) }
                }
                    .tint(Palette.ink2)
                ToggleStrip(
                    items: Self.plates, selected: Self.plates.filter { gym.platesLb.contains($0) },
                    letter: { poundsText($0) }, name: { "\(poundsText($0)) pound plates" }
                ) { gym.platesLb = $0.sorted(by: >) }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            } header: {
                SectionLabel("Barbell")
            } footer: {
                Text("Plates you own in pairs. Used for plate math and for rounding suggested weights.")
            }
            Section(label: "Dumbbells") {
                Stepper(value: $gym.dumbbellMinLb, in: 1...gym.dumbbellMaxLb, step: 1) {
                    LabeledContent("Lightest", value: "\(poundsText(gym.dumbbellMinLb)) lb")
                }
                Stepper(value: $gym.dumbbellMaxLb, in: gym.dumbbellMinLb...250, step: 5) {
                    LabeledContent("Heaviest", value: "\(poundsText(gym.dumbbellMaxLb)) lb")
                }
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
