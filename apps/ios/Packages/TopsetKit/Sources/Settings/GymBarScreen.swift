import DesignSystem
import Store
import SwiftUI
import Training

/// My gym › Bar and plates: the plates the lifter's gym has stood along the ground, then the bar and each size to tick.
struct GymBarScreen: View {
    @Bindable var gym: Gym
    let athlete: Athlete

    @Environment(\.skyTime) private var skyTime

    private var unit: WeightUnit { WeightUnit.current }

    var body: some View {
        let light = TrailLight(at: skyTime ?? .now)
        SkyPage(title: String(localized: "Bar and plates"), light: light, spacing: Space.s5) { place in
            SkyHeader(
                .kit(.plates(unit.plates.filter(gym.platesLb.contains).map(plate))), place: place, light: light
            ) {
                SkyWords(
                    eyebrow: String(localized: "Bar and plates"), title: Self.bar(gym.barLb),
                    detail: Self.jump(gym.platesLb))
            } ground: {
                GroundBar(light: light).padding(.horizontal, Space.s5)
            }
        } rest: {
            PageRows {
                PageMenu("Bar", value: loadLabel(gym.barLb), selection: $gym.barLb) {
                    ForEach(unit.bars, id: \.self) { Text(verbatim: loadLabel($0)).tag($0) }
                }
            }
            TitledSection("Plates") {
                PageRows {
                    ForEach(unit.plates, id: \.self) { row($0) }
                }
                .cue(.selection, trigger: gym.platesLb)
            }
        }
        .savesWeights(of: gym, for: athlete)
    }

    private func plate(_ loadLb: Double) -> WeightPlate {
        WeightPlate(unit.stamped(loadLb), metric: unit == .kilograms)
    }

    private func row(_ loadLb: Double) -> some View {
        let isOn = gym.platesLb.contains(loadLb)
        return Button {
            gym.platesLb = Self.toggled(loadLb, in: gym.platesLb)
        } label: {
            HStack(spacing: Space.s3) {
                PlateDiscs([plate(loadLb)]).opacity(isOn ? 1 : 0.4)
                Text("\(loadLabel(loadLb)) plates").foregroundStyle(isOn ? Palette.ink : Palette.ink2)
                Spacer(minLength: 0)
                Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(Palette.accentText)
                    .opacity(isOn ? 1 : 0)
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    /// "45 lb bar".
    static func bar(_ loadLb: Double) -> String { String(localized: "\(loadLabel(loadLb)) bar") }

    /// The row on My gym: its bar, or "No bar" in a gym with only dumbbells.
    static func barSummary(_ gym: Gym) -> String {
        gym.kit.contains("barbell") ? bar(gym.barLb) : String(localized: "No bar")
    }

    /// The least a lift can go up: "Your smallest jump is 5 lb, 2.5 lb a side". Nil with no plates.
    static func jump(_ platesLb: [Double]) -> String? {
        platesLb.min().map {
            String(localized: "Your smallest jump is \(loadLabel($0 * 2)), \(loadLabel($0)) a side")
        }
    }

    /// The plates once one is ticked or cleared. Sizes the list doesn't show stay as they were.
    static func toggled(_ loadLb: Double, in platesLb: [Double]) -> [Double] {
        (platesLb.contains(loadLb) ? platesLb.filter { $0 != loadLb } : platesLb + [loadLb]).sorted(by: >)
    }
}
