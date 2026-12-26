import Foundation

/// Building up to a max day: six weeks of heavier and fewer reps on the lifts
/// tested, one heavy single that sets the attempts, then a light week. Days
/// count back from the day itself, so a program that starts on any weekday
/// builds to the same Saturday.
public enum MaxDay {
    public enum Lift: String, CaseIterable, Codable, Hashable, Sendable {
        case squat, bench, deadlift

        /// Days between the last heavy workout and the day: a deadlift takes longest to recover from.
        public var lastHeavy: Int {
            switch self {
            case .squat: 8
            case .bench: 7
            case .deadlift: 10
            }
        }
    }

    public static let weeks = 6
    /// Below this there is no time for a heavy single and a light week after a heavy one.
    public static let shortest = 3
    /// The first of the two weeks that open with one heavy rep.
    static let firstSingle = 4
    /// The last light workout is this many days before.
    public static let lastLight = 3
    /// How much lighter a lift's second day in a week is.
    static let secondDay = 0.9
    /// Lifting for this many weeks comes first.
    public static let lifting = 12
    /// Rest between heavy singles and between attempts.
    public static let restSeconds = 300
    /// How hard the heavy singles are: two reps left.
    public static let singleRPE = 8.0

    /// One workout of a tested lift.
    public struct Dose: Hashable, Sendable {
        /// Percent of the max for one rep before the other sets; nil when every set is the same.
        public var single: Double?
        /// The sets after the single, or all of them.
        public var sets: Int
        public var reps: Int
        public var pct: Double
        public var rpe: Double

        public var allSets: Int { sets + (single == nil ? 0 : 1) }
    }

    /// 1 to 6 for a day this many days before; nil before the build-up, and from the day on.
    public static func week(daysOut: Int) -> Int? {
        guard daysOut > 0, daysOut < weeks * 7 else { return nil }
        return weeks - daysOut / 7
    }

    /// Whether a workout this close to the day is left out.
    public static func isRest(daysOut: Int) -> Bool { (0..<lastLight).contains(daysOut) }

    /// The week's heavy workout.
    public static func heavy(week: Int) -> Dose {
        switch week {
        case ...1: Dose(sets: 4, reps: 5, pct: 75, rpe: 8)
        case 2: Dose(sets: 5, reps: 4, pct: 80, rpe: 8)
        case 3: Dose(sets: 4, reps: 3, pct: 85, rpe: 8)
        case 4: Dose(single: 90, sets: 3, reps: 3, pct: 80, rpe: singleRPE)
        case 5: Dose(single: 94, sets: 2, reps: 2, pct: 80, rpe: singleRPE)
        default: Dose(sets: 2, reps: 2, pct: 70, rpe: 6)
        }
    }

    /// The lift's other workouts that week: three sets, a tenth lighter.
    public static func light(week: Int) -> Dose {
        var dose = heavy(week: week)
        guard week < weeks else { return dose }
        dose.single = nil
        dose.sets = 3
        dose.pct = (dose.pct * secondDay).rounded()
        dose.rpe = 7
        return dose
    }

    /// Which of a week's workouts with the lift is its heavy one: the closest to
    /// where its last heavy day falls, the same weekday every week.
    /// - Parameter daysOut: the days before the day of each workout with the lift, in one week.
    public static func heavyDay(_ lift: Lift, in daysOut: [Int]) -> Int? {
        let ideal = lift.lastHeavy - 7
        return daysOut.min { (abs($0 % 7 - ideal), -$0) < (abs($1 % 7 - ideal), -$1) }
    }

    /// Sets of a lift that isn't tested: the same until the last two weeks, half in week 5, none after.
    public static func otherSets(_ sets: Int, week: Int) -> Int {
        switch week {
        case ..<5: sets
        case 5: Swift.max(1, Int((Double(sets) / 2).rounded(.up)))
        default: 0
        }
    }
}

extension MaxDay {
    /// How many more the lifter had after an attempt.
    public enum Left: Int, CaseIterable, Hashable, Sendable {
        case none, one, twoOrMore

        public var rpe: Double { RPE.values.last.map { $0 - Double(rawValue) } ?? 10 }
    }

    /// The day's three weights for a lift.
    public struct Attempts: Codable, Hashable, Sendable {
        public var loads: [Double]

        public init(loads: [Double]) { self.loads = loads }

        /// - Parameters:
        ///   - maxLb: what the lifter should be good for.
        ///   - step: what weights are rounded to, 5 lb or 2.5 kg.
        public init(maxLb: Double, step: Double) {
            let first = MaxDay.round(maxLb * 0.91, to: step)
            let second = Swift.max(first + step, MaxDay.round(maxLb * 0.965, to: step))
            loads = [first, second, Swift.max(second + step, MaxDay.round(maxLb, to: step))]
        }
    }

    public static let attempts = 3

    /// The max a heavy single shows: 295 with two left is about 325.
    public static func max(single loadLb: Double, rpe: Double?) -> Double {
        loadLb * (1 + (1 + RPE.repsInReserve(rpe ?? singleRPE)) / 30)
    }

    /// The next attempt after one made: up 5% with two left, 3% with one, and
    /// one small step with none. An easy one never goes below what was planned.
    public static func next(after loadLb: Double, left: Left, planned: Double?, step: Double) -> Double {
        let least = loadLb + step
        switch left {
        case .twoOrMore: return Swift.max(least, round(loadLb * 1.05, to: step), planned ?? 0)
        case .one: return Swift.max(least, round(loadLb * 1.03, to: step))
        case .none: return least
        }
    }

    static func round(_ loadLb: Double, to step: Double) -> Double {
        guard step > 0 else { return loadLb }
        return (loadLb / step).rounded() * step
    }
}
