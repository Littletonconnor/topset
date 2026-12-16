import DesignSystem
import SwiftUI
import Training

/// The line over the keypad's bar on a barbell lift: what goes on each side
/// of the bar for the weight being typed, from the lifter's own gym.
extension SetKeypad {
    struct Plates: Equatable {
        let line: String?

        /// Shown for barbell lifts only, filled while the weight is typed and
        /// the lifter's gym can make it.
        init?(loading: LoadingType?, field: SetEntry.Field, loadLb: Double?, gym: GymInput) {
            guard loading == .barbell else { return nil }
            guard field == .weight, let loadLb else {
                line = nil
                return
            }
            line = PlateMath.hint(loadLb: loadLb, gym: gym)
        }
    }

    func plateLine(_ line: String?) -> some View {
        Text(verbatim: line ?? " ")
            .font(.topsetFootnote).monospacedDigit()
            .foregroundStyle(Palette.ink2)
            .lineLimit(1).minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity)
            .accessibilityHidden(line == nil)
    }
}
