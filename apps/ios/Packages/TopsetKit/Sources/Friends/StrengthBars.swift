import DesignSystem
import Foundation
import Store
import Training

/// The rack's bars for a lift: each level's estimated max, loaded with the
/// plates or the pair of dumbbells nearest to it in the lifter's unit.
enum StrengthBars {
    /// A 180 lb man's bars are drawn, with no weights beside them, until the lifter's own are known.
    private static let typical = LiftLevel.Lifter(scale: .men, bodyweightLb: 180, age: nil)

    static func bars(for id: String, lifter: LiftLevel.Lifter?, unit: WeightUnit = .current) -> [RackBar] {
        let lines = LiftLevel.thresholds(id, lifter: lifter ?? typical) ?? []
        let isDumbbell = Catalog.exercise(id)?.equipment.first == "dumbbell"
        return zip(LiftLevel.Level.allCases, lines).map { level, pounds in
            RackBar(
                name: FriendsText.level(level.rawValue),
                weight: lifter == nil ? nil : weight(pounds, isDumbbell: isDumbbell, unit: unit),
                load: isDumbbell
                    ? .dumbbells(size: pounds / (lines.last ?? pounds)) : .plates(plates(pounds, unit: unit)))
        }
    }

    private static func weight(_ pounds: Double, isDumbbell: Bool, unit: WeightUnit) -> String {
        let load = loadLabel(pounds, unit: unit, whole: true)
        return isDumbbell ? String(localized: "\(load) a hand") : load
    }

    /// Each side's plates for the bar nearest this weight, heaviest first.
    static func plates(_ pounds: Double, unit: WeightUnit) -> [WeightPlate] {
        let gym = unit.standardGym
        // In quarters, so a 1.25 stays exact.
        let smallest = unit == .pounds ? 10 : 5
        let side = (unit.fromPounds(pounds) - unit.stamped(gym.barLb)) / 2 * 4
        var left = max(0, Int((side / Double(smallest)).rounded()) * smallest)
        return gym.platesLb.map(unit.stamped).sorted(by: >).flatMap { plate -> [WeightPlate] in
            let quarters = Int((plate * 4).rounded())
            let count = left / quarters
            left -= count * quarters
            return Array(repeating: WeightPlate(plate, metric: unit == .kilograms), count: count)
        }
    }
}
