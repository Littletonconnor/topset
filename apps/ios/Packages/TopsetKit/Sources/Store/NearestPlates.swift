import Foundation
import Training

/// The plates for a weight nobody typed, such as an estimated max or a goal:
/// the nearest bar the usual gym can load.
public enum NearestPlates {
    /// Each side's plates as stamped, heaviest first.
    public static func side(_ pounds: Double, unit: WeightUnit = .current) -> [Double] {
        let gym = unit.standardGym
        // In quarters, so a 1.25 stays exact.
        let smallest = unit == .pounds ? 10 : 5
        let side = (unit.fromPounds(pounds) - unit.stamped(gym.barLb)) / 2 * 4
        return plates(quarters: max(0, Int((side / Double(smallest)).rounded()) * smallest), unit: unit)
    }

    /// The plates that take each side from one weight to a heavier one, on top of those already there.
    public static func toGo(from pounds: Double, to target: Double, unit: WeightUnit = .current) -> [Double] {
        let now = side(pounds, unit: unit).reduce(0, +)
        let then = side(target, unit: unit).reduce(0, +)
        return plates(quarters: max(0, Int(((then - now) * 4).rounded())), unit: unit)
    }

    private static func plates(quarters: Int, unit: WeightUnit) -> [Double] {
        var left = quarters
        return unit.standardGym.platesLb.map(unit.stamped).sorted(by: >).flatMap { plate -> [Double] in
            let size = Int((plate * 4).rounded())
            let count = left / size
            left -= count * size
            return Array(repeating: plate, count: count)
        }
    }
}
