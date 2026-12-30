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
        let starts = lines.map { loadLabel(startLb($0, unit: unit), unit: unit, whole: true) }
        return LiftLevel.Level.allCases.indices.prefix(lines.count).map { place in
            // Everyone under Novice is a Beginner, so theirs has a top and no bottom.
            let under = place == 0 ? String(localized: "under \(starts[1])") : nil
            let weight = under ?? String(localized: "from \(starts[place])")
            return RackBar(
                name: StrengthText.levelName(LiftLevel.Level.allCases[place]),
                weight: lifter == nil ? nil : isDumbbell ? String(localized: "\(weight) a hand") : weight,
                short: lifter == nil ? nil : under ?? starts[place],
                load: isDumbbell
                    ? .dumbbells(size: lines[place] / (lines.last ?? lines[place]))
                    : .plates(plates(lines[place], unit: unit)))
        }
    }

    /// The first whole pound or kilogram that reaches a level, in pounds. Est.
    /// maxes read whole, so the numbers on the page always agree.
    static func startLb(_ line: Double, unit: WeightUnit = .current) -> Double {
        // A line a hair over a whole number, from converting it, is that number.
        unit.toPounds((unit.fromPounds(line) - 1e-6).rounded(.up))
    }

    /// Each side's plates for the bar nearest this weight, heaviest first.
    static func plates(_ pounds: Double, unit: WeightUnit) -> [WeightPlate] {
        NearestPlates.side(pounds, unit: unit).map { WeightPlate($0, metric: unit == .kilograms) }
    }
}
