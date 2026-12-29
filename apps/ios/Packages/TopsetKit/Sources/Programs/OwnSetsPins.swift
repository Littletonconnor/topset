import DesignSystem
import Foundation
import Store
import Training

/// What each number of sets a week did for the lift, as stacks of gold plates: one for each pound a month.
enum OwnSetsPins {
    /// A pin's most plates; a bigger gain than this many pounds shares them out.
    private static let most = 8

    static func pins(_ find: OwnSetsFind) -> [PlatePins.Pin] {
        let shown = find.shown
        return zip(shown, plates(shown.map(\.lbMonth))).map { stretch, plates in
            let gain = String(localized: "\(OwnSetsText.gain(stretch)) a month")
            let sets = CoachText.sets(stretch.sets)
            let when = OwnSetsText.when(stretch)
            return PlatePins.Pin(
                id: "\(stretch.from)", label: gain, detail: "\(sets)\n\(when)", done: plates, best: plates,
                spoken: "\(sets), \(when): \(gain)")
        }
    }

    /// A plate for each pound, scaled down together when the best has more than a pin holds.
    static func plates(_ gains: [Double]) -> [Int] {
        let scale = min(1, Double(most) / max(gains.max() ?? 0, 1))
        return gains.map { max(0, Int(($0 * scale).rounded())) }
    }
}
