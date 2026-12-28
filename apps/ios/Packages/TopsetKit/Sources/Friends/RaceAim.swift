import Contracts
import DesignSystem
import Foundation
import Training

/// What a challenge is played to: how many push-ups, how much of the deck,
/// which lift at which weight, or how far.
struct RaceAim: Equatable {
    /// The lift, for one that is on a lift.
    var exerciseID: String?
    /// Push-ups to get to, or cards in the deck.
    var target: Int?
    var loadLb: Double?
    var metres: Double?

    init(exerciseID: String? = nil, target: Int? = nil, loadLb: Double? = nil, metres: Double? = nil) {
        self.exerciseID = exerciseID
        self.target = target
        self.loadLb = loadLb
        self.metres = metres
    }

    init(_ challenge: ChallengeRecord) {
        self.init(
            exerciseID: challenge.exerciseID, target: challenge.target, loadLb: challenge.loadLb,
            metres: challenge.goalM)
    }

    init(_ result: ChallengeResultRecord) {
        self.init(
            exerciseID: result.exerciseID, target: result.target, loadLb: result.loadLb, metres: result.goalM)
    }

    /// What a new one opens on.
    static func usual(_ kind: Race.Kind, unit: WeightUnit = .current) -> RaceAim {
        switch kind {
        case .pushUps: RaceAim(target: 100)
        case .deck: RaceAim(target: 26)
        case .mostReps: RaceAim(exerciseID: lifts[0], loadLb: loads(unit)[1])
        case .firstMiles: RaceAim(metres: distances(unit)[1])
        default: RaceAim()
        }
    }

    // MARK: What a new one can be

    static let pushUps = [50, 100, 250]
    static let decks = [13, 26, 52]

    /// Barbell lifts nearly every gym has, each with one weight for everyone.
    static let lifts = [
        "barbell-bench-press", "back-squat", "deadlift", "overhead-press", "barbell-row", "front-squat",
    ]

    /// The bar with whole pairs of plates on it, in pounds: 95 to 315 lb, or 40 to 140 kg.
    static func loads(_ unit: WeightUnit = .current) -> [Double] {
        (unit == .pounds ? [95, 135, 185, 225, 275, 315] : [40, 60, 80, 100, 120, 140]).map(unit.toPounds)
    }

    /// In metres: 10, 26.2 and 50 miles, or 15, 42.2 and 80 km.
    static func distances(_ unit: WeightUnit = .current) -> [Double] {
        let long = DistanceUnit.long.symbol(unit: unit).metres
        return unit == .pounds ? [10 * long, marathon, 50 * long] : [15 * long, marathon, 80 * long]
    }

    /// How far apart the small plates along a trail are: 5 miles, or 5 km.
    static func milestone(_ unit: WeightUnit = .current) -> Double {
        5 * DistanceUnit.long.symbol(unit: unit).metres
    }

    private static let marathon = 42_195.0

    // MARK: How it reads

    /// The same plates in both units: 135 lb is 60 kg to someone lifting in kilograms.
    private static let samePlates: [(lb: Double, kg: Double)] = [(45, 20), (135, 60), (225, 100), (315, 140)]

    /// "135 lb", "60 kg".
    static func load(_ pounds: Double, unit: WeightUnit = .current) -> String {
        let same = samePlates.first {
            abs($0.lb - pounds) < 0.5 || abs(WeightUnit.kilograms.toPounds($0.kg) - pounds) < 0.5
        }
        return loadLabel(same.map { unit.toPounds(unit == .pounds ? $0.lb : $0.kg) } ?? pounds, unit: unit)
    }

    /// "26.2", in the lifter's own unit.
    static func distance(_ metres: Double, unit: WeightUnit = .current) -> String {
        ChallengeText.tenth(metres / DistanceUnit.long.symbol(unit: unit).metres)
    }
}
