import DesignSystem
import Store
import SwiftUI
import Training

/// My gym › Dumbbells: the lifter's own rack, then the lightest, the heaviest and the steps between.
struct GymDumbbellsScreen: View {
    @Bindable var gym: Gym
    let athlete: Athlete

    @Environment(\.skyTime) private var skyTime

    private var unit: WeightUnit { WeightUnit.current }

    var body: some View {
        let light = TrailLight(at: skyTime ?? .now)
        SkyPage(title: String(localized: "Dumbbells"), light: light) { place in
            SkyHeader(
                .kit(
                    .dumbbells(
                        Self.rack(from: gym.dumbbellMinLb, to: gym.dumbbellMaxLb, by: gym.dumbbellStepLb))),
                place: place, light: light
            ) {
                SkyWords(
                    eyebrow: String(localized: "Dumbbells"),
                    title: String(localized: "\(loadText(gym.dumbbellMinLb)) to \(loadLabel(gym.dumbbellMaxLb))"),
                    detail: String(localized: "Your programs only use what’s on this rack"))
            } ground: {
            }
        } rest: {
            PageRows {
                NumberField(
                    "Lightest", value: $gym.dumbbellMinLb, unit: unit.symbol, scale: unit.fromPounds(1), in: 1...250)
                NumberField(
                    "Heaviest", value: $gym.dumbbellMaxLb, unit: unit.symbol, scale: unit.fromPounds(1), in: 1...250)
                LabeledContent("Steps") {
                    Picker("Steps", selection: $gym.dumbbellStepLb) {
                        ForEach(unit.dumbbellSteps, id: \.self) { Text(verbatim: loadLabel($0)).tag($0) }
                    }
                    .labelsHidden()
                    .tint(Palette.ink2)
                }
            }
        }
        .savesWeights(of: gym, for: athlete)
    }

    /// Every dumbbell's number, lightest first; of more than the picture holds, every other one or every third.
    static func rack(from lightest: Double, to heaviest: Double, by step: Double) -> [String] {
        guard step > 0, heaviest >= lightest else { return [] }
        let count = Int(((heaviest - lightest) / step + 0.001).rounded(.down)) + 1
        let every = max(1, Int((Double(count) / Double(OwnKit.mostDumbbells)).rounded(.up)))
        return stride(from: 0, to: count, by: every).map { loadText(lightest + Double($0) * step) }
    }
}
