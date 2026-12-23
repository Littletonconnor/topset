import Foundation
import Training

/// What a set's weight looks like in the gym: the plates on each side of a
/// straight bar, a dumbbell, a kettlebell or a weight stack. Every other lift
/// is best shown as the lifter doing it.
public enum LiftLoad: Equatable, Sendable {
    /// The plates on each side, as stamped, heaviest first.
    case bar([Double])
    case dumbbell(String)
    case kettlebell(String)
    /// `share` is how far down the stack the pin goes, from 0 to 1.
    case stack(String, share: Double)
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
            // A weight this gym's plates can't make is shown as the lift, never as the wrong plates.
            guard let plates = PlateMath.perSide(loadLb: loadLb, gym: gym) else { return }
            self = .bar(plates.map { unit.stamped($0) })
        case "dumbbell": self = .dumbbell(label)
        case "kettlebell": self = .kettlebell(label)
        case "cable" where exercise.loadingType == .cable, "machine" where exercise.loadingType == .machine:
            self = .stack(label, share: min(1, loadLb / Self.fullStackLb))
        default: return
        }
    }

    /// The plates for each side of every barbell lift in `loads` that has a
    /// bar to show, worked out off the main actor for a whole list at once.
    @concurrent
    public static func bars(_ loads: [String: Double], gym: GymInput) async -> [String: [Double]] {
        loads.reduce(into: [:]) { bars, load in
            if case .bar(let plates) = LiftLoad(Catalog.exercise(load.key), loadLb: load.value, gym: gym) {
                bars[load.key] = plates
            }
        }
    }
}
