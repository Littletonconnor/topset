// Lift levels: Beginner to Elite on one lift, judged against lifters of the
// same sex, size and age. The base standards are men's estimated maxes at
// 180 lb body weight, as multiples of body weight, for the squat, bench press
// and deadlift. They bend along the DOTS body-weight curve, with DOTS's female
// coefficients for women's standards, and ease with the masters age multiple
// from 40. Lifts related to those three by a measured ratio inherit their
// standards through it. Any other lift has no level.
// Ported from packages/training/src/liftLevel.ts.

import Foundation

public enum LiftLevel {
    /// Whose standards a lift is judged by.
    public enum Scale: String, Codable, CaseIterable, Sendable {
        case men
        case women

        /// The scale for a profile's sex ("male", "female"), or nil when it names neither.
        public init?(sex: String?) {
            switch sex {
            case "male": self = .men
            case "female": self = .women
            default: return nil
            }
        }
    }

    public enum Level: String, Codable, CaseIterable, Sendable, Comparable {
        case beginner
        case novice
        case intermediate
        case advanced
        case elite

        public static func < (lhs: Level, rhs: Level) -> Bool {
            allCases.firstIndex(of: lhs) ?? 0 < allCases.firstIndex(of: rhs) ?? 0
        }
    }

    public struct Next: Codable, Equatable, Sendable {
        public let level: Level
        public let atLb: Double
    }

    public struct Reading: Codable, Equatable, Sendable {
        public let level: Level
        /// The next level and the estimated max it starts at, or nil at Elite.
        public let next: Next?
    }

    public struct Lifter: Sendable {
        public let scale: Scale
        public let bodyweightLb: Double
        /// The age reached this year, or nil when unknown.
        public let age: Int?

        public init(scale: Scale, bodyweightLb: Double, age: Int?) {
            self.scale = scale
            self.bodyweightLb = bodyweightLb
            self.age = age
        }
    }

    /// Men's estimated max at 180 lb body weight, as a multiple of body weight, Beginner to Elite.
    private static let base: [String: [Double]] = [
        "back-squat": [0.81, 1.16, 1.61, 2.12, 2.68],
        "barbell-bench-press": [0.67, 0.92, 1.23, 1.58, 1.96],
        "deadlift": [1.08, 1.45, 1.89, 2.39, 2.92],
    ]

    /// Lifts standards reach through a measured ratio to a base lift: base, men's ratio, women's ratio.
    private static let derived: [String: (from: String, men: Double, women: Double)] = [
        "front-squat": ("back-squat", 0.8, 0.83),
        "incline-barbell-bench-press": ("barbell-bench-press", 0.85, 0.85),
        "dumbbell-bench-press": ("barbell-bench-press", 0.38, 0.38),
        "overhead-press": ("barbell-bench-press", 0.64, 0.64),
        "barbell-row": ("barbell-bench-press", 0.85, 0.85),
        "romanian-deadlift": ("deadlift", 0.7, 0.7),
    ]

    /// The lifts that have levels.
    public static var lifts: [String] { Array(base.keys) + Array(derived.keys) }

    private static let dotsCoefficients: [Scale: [Double]] = [
        .men: [-307.750_76, 24.090_075_6, -0.191_875_922_1, 0.000_739_129_3, -0.000_001_093],
        .women: [-57.962_88, 13.617_503_2, -0.112_665_549_5, 0.000_515_856_8, -0.000_001_070_6],
    ]
    private static let dotsRangeKg: [Scale: ClosedRange<Double>] = [.men: 40...210, .women: 40...150]

    /// McCulloch masters age multiples from 40 to 80; older lifters use 80's.
    private static let masters: [Double] = [
        1, 1.01, 1.02, 1.031, 1.043, 1.055, 1.068, 1.082, 1.097, 1.113, 1.13, 1.147, 1.165, 1.184, 1.204, 1.225, 1.246,
        1.268, 1.291, 1.315, 1.34, 1.366, 1.393, 1.421, 1.45, 1.48, 1.511, 1.543, 1.576, 1.61, 1.645, 1.681, 1.718,
        1.756, 1.795, 1.835, 1.876, 1.918, 1.961, 2.005, 2.05,
    ]

    /// Above the line by this share before a level goes up; below by `down` before it comes down.
    public static let up = 0.01
    public static let down = 0.03

    private static func dots(_ kg: Double, _ scale: Scale) -> Double {
        let range = dotsRangeKg[scale] ?? 40...210
        let clamped = min(range.upperBound, max(range.lowerBound, kg))
        var power = 1.0
        var sum = 0.0
        for value in dotsCoefficients[scale] ?? [] {
            sum += value * power
            power *= clamped
        }
        return sum
    }

    /// The masters multiple for an age; 1 under 40.
    public static func ageMultiple(_ age: Int?) -> Double {
        guard let age, age >= 40 else { return 1 }
        return masters[min(masters.count - 1, age - 40)]
    }

    private static func multiples(_ liftId: String, _ scale: Scale) -> [Double]? {
        if let line = base[liftId] { return line }
        guard let ratio = derived[liftId], let from = base[ratio.from] else { return nil }
        let factor = scale == .men ? ratio.men : ratio.women
        return from.map { $0 * factor }
    }

    /// The estimated max, in pounds to a tenth, each level starts at; nil when the lift has no standards.
    public static func thresholds(_ liftId: String, lifter: Lifter) -> [Double]? {
        guard let line = multiples(liftId, lifter.scale) else { return nil }
        let referenceKg = 180 * WeightUnit.kilogramsPerPound
        let bend = dots(lifter.bodyweightLb * WeightUnit.kilogramsPerPound, lifter.scale) / dots(referenceKg, .men)
        let ease = ageMultiple(lifter.age)
        return line.map { roundHalfUp($0 * 180 * bend / ease * 10) / 10 }
    }

    /// The level an estimated max earns. With the level shown last time, it goes
    /// up only once past the next line by `up` and down only once under its own
    /// line by `down`. Below Beginner's line is still Beginner.
    public static func reading(_ liftId: String, e1rmLb: Double, lifter: Lifter, previous: Level? = nil) -> Reading? {
        guard let lines = thresholds(liftId, lifter: lifter) else { return nil }
        var index = lines.lastIndex { e1rmLb >= $0 } ?? 0
        if let previous {
            var held = Level.allCases.firstIndex(of: previous) ?? 0
            while held + 1 < lines.count && e1rmLb >= lines[held + 1] * (1 + up) { held += 1 }
            while held > 0 && e1rmLb < lines[held] * (1 - down) { held -= 1 }
            index = held
        }
        let levels = Level.allCases
        let next = index + 1 < levels.count ? Next(level: levels[index + 1], atLb: lines[index + 1]) : nil
        return Reading(level: levels[index], next: next)
    }
}
