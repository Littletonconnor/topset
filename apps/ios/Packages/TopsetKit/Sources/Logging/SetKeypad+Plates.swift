import DesignSystem
import Foundation
import SwiftUI
import Training

/// The line over the keypad's bar on a barbell lift: the plates that go on
/// each side for the weight being typed, from the lifter's own gym.
extension SetKeypad {
    struct Plates: Equatable {
        let load: PlatesToLoad?

        /// Shown for straight-bar lifts only, filled while the weight is typed and
        /// the lifter's gym can make it.
        init?(straightBar: Bool, field: SetEntry.Field, loadLb: Double?, gym: GymInput) {
            guard straightBar else { return nil }
            guard field == .weight, let loadLb else {
                load = nil
                return
            }
            load = PlatesToLoad(loadLb: loadLb, gym: gym)
        }
    }

    /// The line over the bar: the plates for the weight being typed, or the
    /// rest left on any other number. Its place is kept once there is either,
    /// so the keys never jump.
    @ViewBuilder var topLine: some View {
        if let load = plates?.load {
            PlatesLine(load: load).padding(.horizontal, Space.s2)
        } else if let restEndsAt {
            TimelineView(.periodic(from: .now, by: 0.25)) { context in
                wordLine(Self.restLine(restEndsAt.timeIntervalSince(context.date)))
            }
        } else if plates != nil {
            wordLine(nil)
        }
    }

    /// "Rest 1:32", then "Rest over".
    static func restLine(_ remaining: TimeInterval) -> String {
        let seconds = RestDock.seconds(remaining)
        return seconds > 0
            ? String(localized: "Rest \(RestDock.clock(seconds))") : String(localized: "Rest over")
    }

    private func wordLine(_ line: String?) -> some View {
        Text(verbatim: line ?? " ")
            .font(.topsetFootnote).monospacedDigit()
            .foregroundStyle(Palette.ink2)
            .lineLimit(1).minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity, minHeight: plates == nil ? nil : HitTarget.min)
            .accessibilityHidden(line == nil)
    }
}
