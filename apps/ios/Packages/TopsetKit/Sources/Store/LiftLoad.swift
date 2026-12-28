import Foundation
import Training

/// What a set's weight looks like in the gym: the plates on each side of a
/// straight bar, a dumbbell, a kettlebell, a ball or a weight stack, and for
/// anything else the plates that weigh as much. A set with no weight is best
/// shown as the lifter doing it.
public enum LiftLoad: Equatable, Sendable {
    /// The plates on each side, as stamped, heaviest first.
    case bar([Double])
    case dumbbell(String)
    case kettlebell(String)
    /// `share` is how far down the stack the pin goes, from 0 to 1.
    case stack(String, share: Double)
    case ball(String)
    /// Everything the lifter moves as this gym's plates, as stamped, heaviest first.
    case plates([Double], label: String)
    case lifter

    /// A stack's pin is drawn at the bottom for this much weight. Stacks
    /// differ, so where the pin sits is a rough idea and only the number is exact.
    private static let fullStackLb = 160.0

    public init(_ exercise: CatalogExercise?, loadLb: Double?, gym: GymInput, unit: WeightUnit = .current) {
        self = .lifter
        guard let exercise, let loadLb, loadLb > 0 else { return }
        let label = loadText(loadLb, unit: unit)
        switch exercise.equipment.first {
        case "barbell" where exercise.usesStraightBar:
            // A weight this gym's plates can't make is never shown as the wrong plates on the bar.
            guard let plates = PlateMath.perSide(loadLb: loadLb, gym: gym) else {
                self = .pile(loadLb, gym: gym, unit: unit)
                return
            }
            self = .bar(plates.map { unit.stamped($0) })
        case "dumbbell": self = .dumbbell(label)
        case "kettlebell": self = .kettlebell(label)
        case "cable" where exercise.loadingType == .cable, "machine" where exercise.loadingType == .machine:
            self = .stack(label, share: min(1, loadLb / Self.fullStackLb))
        case "medicine_ball", "slam_ball", "atlas_stone": self = .ball(label)
        default: self = .pile(loadLb, gym: gym, unit: unit)
        }
    }

    /// What to pick up for a set: its weight, or what the lift is loaded on while it has none.
    public static func forSet(
        _ exercise: CatalogExercise?, loadLb: Double?, gym: GymInput, unit: WeightUnit = .current
    ) -> LiftLoad {
        guard let loadLb, loadLb > 0 else { return .empty(exercise) }
        return LiftLoad(exercise, loadLb: loadLb, gym: gym, unit: unit)
    }

    /// What a lift is loaded on before it has a weight: a bare bar, or the
    /// weight with no number. A lift done without one is the lifter.
    public static func empty(_ exercise: CatalogExercise?) -> LiftLoad {
        guard let exercise, exercise.loadingType != .bodyweight, exercise.loadingType != .time else { return .lifter }
        switch exercise.equipment.first {
        case "barbell" where exercise.usesStraightBar: return .bar([])
        case "dumbbell": return .dumbbell("")
        case "kettlebell": return .kettlebell("")
        case "cable" where exercise.loadingType == .cable, "machine" where exercise.loadingType == .machine:
            return .stack("", share: 0)
        case "medicine_ball", "slam_ball", "atlas_stone": return .ball("")
        default: return .plates([], label: "")
        }
    }

    /// The whole weight as plates, heaviest first. What the smallest plate can't make up is left to the number.
    private static func pile(_ loadLb: Double, gym: GymInput, unit: WeightUnit) -> LiftLoad {
        let sizes = gym.platesLb.filter { $0 > 0 }.sorted(by: >)
        var left = loadLb
        var plates: [Double] = []
        for plate in sizes {
            // A hair over, because kilograms are kept in pounds.
            let count = Int((left / plate + 1e-6).rounded(.down))
            left -= Double(count) * plate
            plates += Array(repeating: unit.stamped(plate), count: count)
        }
        return .plates(plates, label: loadText(loadLb, unit: unit))
    }
}
