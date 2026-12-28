import DesignSystem
import Store
import SwiftUI
import Training

/// My gym › Dumbbells: the lightest, the heaviest and the steps between.
struct GymDumbbellsScreen: View {
    @Bindable var gym: Gym
    let athlete: Athlete

    @Environment(\.dynamicTypeSize) private var typeSize

    private var unit: WeightUnit { WeightUnit.current }

    var body: some View {
        Form {
            Section {
                if !typeSize.isAccessibilitySize {
                    GymWeight(.dumbbell, label: loadText(gym.dumbbellMaxLb))
                        .frame(maxWidth: .infinity)
                        .frame(height: 148)
                        .listRowSeparator(.hidden)
                }
                NumberField(
                    "Lightest", value: $gym.dumbbellMinLb, unit: unit.symbol, scale: unit.fromPounds(1), in: 1...250)
                NumberField(
                    "Heaviest", value: $gym.dumbbellMaxLb, unit: unit.symbol, scale: unit.fromPounds(1), in: 1...250)
                Picker("Steps", selection: $gym.dumbbellStepLb) {
                    ForEach(unit.dumbbellSteps, id: \.self) { Text(verbatim: loadLabel($0)).tag($0) }
                }
                .tint(Palette.ink2)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Dumbbells")
        .navigationBarTitleDisplayMode(.inline)
        .savesWeights(of: gym, for: athlete)
    }
}
