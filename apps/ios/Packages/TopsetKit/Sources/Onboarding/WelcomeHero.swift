import DesignSystem
import SwiftUI
import Training

/// The welcome picture: an empty bar whose plates slide on one at a time as
/// the page opens, in the unit this iPhone's region lifts in. With Reduce
/// Motion the bar is loaded from the start.
struct WelcomeHero: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var loaded = 0

    static let height: CGFloat = 300

    /// 230 lb or 100 kg on the bar, one plate of each size.
    static func plates(_ unit: WeightUnit) -> [WeightPlate] {
        let weights: [Double] = unit == .kilograms ? [25, 10, 5] : [45, 25, 10, 5]
        return weights.map { WeightPlate($0, metric: unit == .kilograms) }
    }

    var body: some View {
        let plates = Self.plates(.current)
        WeightBar(plates: Array(plates.prefix(reduceMotion ? plates.count : loaded)), leading: Space.s2)
            .frame(height: Self.height)
            .task {
                for count in plates.indices {
                    // Cancelled when the page goes: the rest are simply on it next time.
                    try? await Task.sleep(for: .milliseconds(count == 0 ? 350 : 260))
                    loaded = count + 1
                }
            }
    }
}

#Preview {
    WelcomeHero()
        .background(Palette.bg)
}
