import Contracts
import Foundation
import Training

/// How runs read in a miles duel: distance in the lifter's
/// long unit, miles or kilometres, never a ranking.
extension ChallengeText {
    /// "3.1 mi", or "3.1 mi · 62% of usual" in an evened miles duel.
    static func ran(metres: Double, ofUsual percent: Double?, unit: WeightUnit = .current) -> String {
        guard let percent else { return distance(metres, unit: unit) }
        return "\(distance(metres, unit: unit)) · \(Int(percent.rounded()))% of usual"
    }

    /// "3.1 mi", or "5 km" for a lifter on kilograms, to the tenth.
    static func distance(_ metres: Double, unit: WeightUnit = .current) -> String {
        FriendsText.distance(metres, tenths: true, unit: unit)
    }
}
