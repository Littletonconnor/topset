import DesignSystem
import Foundation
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

    /// The line over the bar: the plates for the weight being typed, or the
    /// rest left on any other number. Its place is kept once there is either,
    /// so the keys never jump.
    @ViewBuilder var topLine: some View {
        if let line = plates?.line {
            plateLine(line)
        } else if let restEndsAt {
            TimelineView(.periodic(from: .now, by: 0.25)) { context in
                plateLine(Self.restLine(restEndsAt.timeIntervalSince(context.date)))
            }
        } else if plates != nil {
            plateLine(nil)
        }
    }

    /// "Rest 1:32", then "Rest over".
    static func restLine(_ remaining: TimeInterval) -> String {
        let seconds = RestDock.seconds(remaining)
        return seconds > 0
            ? String(localized: "Rest \(RestDock.clock(seconds))") : String(localized: "Rest over")
    }

    private func plateLine(_ line: String?) -> some View {
        Text(verbatim: line ?? " ")
            .font(.topsetFootnote).monospacedDigit()
            .foregroundStyle(Palette.ink2)
            .lineLimit(1).minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity)
            .accessibilityHidden(line == nil)
    }
}
