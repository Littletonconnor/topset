import Contracts
import Foundation
import Training

/// How runs read in a miles duel or a miles goal: distance in the lifter's
/// long unit, miles or kilometres, never a ranking.
extension ChallengeText {
    /// "3.1 mi", or "3.1 mi · 62% of usual" in an evened miles duel.
    static func ran(metres: Double, ofUsual percent: Double?, unit: WeightUnit = .current) -> String {
        guard let percent else { return distance(metres, unit: unit) }
        return "\(distance(metres, unit: unit)) · \(Int(percent.rounded()))% of usual"
    }

    /// "3.1 mi", or "5 km" for a lifter on kilograms.
    static func distance(_ metres: Double, unit: WeightUnit = .current) -> String {
        DistanceUnit.long.text(metres, unit: unit)
    }

    /// "12.4 of 40 mi together", for a miles goal.
    static func goalProgress(_ challenge: ChallengeRecord) -> String? {
        guard challenge.kind == .milesGoal, let goal = challenge.goalM else { return nil }
        let run = challenge.members.compactMap(\.metres).reduce(0, +)
        let unit = DistanceUnit.long
        return "\(groupedRunText(unit.value(ofMetres: run))) of \(distance(goal)) together"
    }

    private static func groupedRunText(_ value: Double) -> String {
        let text = String(format: "%.2f", value)
        var trimmed = text
        while trimmed.hasSuffix("0") { trimmed.removeLast() }
        if trimmed.hasSuffix(".") { trimmed.removeLast() }
        return trimmed
    }
}
