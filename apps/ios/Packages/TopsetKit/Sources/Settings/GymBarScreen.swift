import DesignSystem
import Store
import SwiftUI
import Training

/// My gym › Bar and plates: the bar, and the plates owned in pairs as the
/// plates themselves, to tap.
struct GymBarScreen: View {
    @Bindable var gym: Gym
    let athlete: Athlete

    @Environment(\.dynamicTypeSize) private var typeSize

    private var unit: WeightUnit { WeightUnit.current }

    var body: some View {
        Form {
            Section {
                if !typeSize.isAccessibilitySize { picture }
                Picker("Bar", selection: $gym.barLb) {
                    ForEach(unit.bars, id: \.self) { Text(verbatim: loadLabel($0)).tag($0) }
                }
                .tint(Palette.ink2)
                plates
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Bar and plates")
        .navigationBarTitleDisplayMode(.inline)
        .savesWeights(of: gym, for: athlete)
    }

    /// The bar with one of each plate the gym has, down to the 10s.
    private var picture: some View {
        let owned = unit.plates.filter(gym.platesLb.contains).prefix(3)
        return WeightBar(
            plates: owned.map { WeightPlate(unit.stamped($0), metric: unit == .kilograms) }, leading: Space.s5
        )
        .frame(height: 148)
        .listRowInsets(EdgeInsets())
        .listRowSeparator(.hidden)
    }

    private var plates: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Plates").foregroundStyle(Palette.ink)
            PlatePicker(
                plates: unit.plates.map { plate in
                    .init(
                        loadLb: plate, stamped: unit.stamped(plate),
                        name: String(localized: "\(loadLabel(plate)) plates"))
                }, selected: gym.platesLb, metric: unit == .kilograms
            ) { plates in
                // Sizes the strip doesn't show stay as they were.
                let unshown = gym.platesLb.filter { !unit.plates.contains($0) }
                gym.platesLb = (plates + unshown).sorted(by: >)
            }
        }
        .padding(.vertical, Space.s1)
    }
}
