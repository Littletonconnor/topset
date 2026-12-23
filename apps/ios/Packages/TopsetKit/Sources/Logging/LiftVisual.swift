import DesignSystem
import Foundation
import Store
import Training

/// What a lift's picture shows for the set you're on. A bar, dumbbell,
/// kettlebell or weight stack shows the weight to pick; every other lift
/// shows the lifter doing it, so no exercise is ever without a picture.
enum LiftVisual: Equatable {
    /// A straight bar with these plates on each side.
    case bar([WeightPlate])
    case weight(GymWeight.Kind, label: String, share: Double)
    /// The lifter, in the light of the hour.
    case scene

    /// A stack's pin is drawn at the bottom for this much weight. Stacks
    /// differ, so where the pin sits is a rough idea and only the number is exact.
    private static let fullStackLb = 160.0

    init(_ exercise: CatalogExercise?, loadLb: Double?, gym: GymInput, unit: WeightUnit = .current) {
        self = .scene
        guard let exercise, let loadLb, loadLb > 0 else { return }
        let label = loadText(loadLb, unit: unit)
        switch exercise.equipment.first {
        case "barbell" where exercise.usesStraightBar:
            // A weight this gym's plates can't make is shown as the lift, never as the wrong plates.
            guard let plates = PlateMath.perSide(loadLb: loadLb, gym: gym) else { return }
            self = .bar(plates.map { WeightPlate(Self.stamped($0, unit: unit), metric: unit == .kilograms) })
        case "dumbbell": self = .weight(.dumbbell, label: label, share: 0)
        case "kettlebell": self = .weight(.kettlebell, label: label, share: 0)
        case "cable" where exercise.loadingType == .cable, "machine" where exercise.loadingType == .machine:
            self = .weight(.stack, label: label, share: min(1, loadLb / Self.fullStackLb))
        default: return
        }
    }

    /// The number on the plate: "20", not "19.999".
    private static func stamped(_ pounds: Double, unit: WeightUnit) -> Double {
        (unit.fromPounds(pounds) * 100).rounded() / 100
    }
}
