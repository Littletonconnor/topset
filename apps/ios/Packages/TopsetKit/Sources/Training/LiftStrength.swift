// One lift's strength figures: the set that earns its level, and how much
// stronger it got in 12 weeks. Ported from packages/training/src/liftStrength.ts,
// which the server runs for friends.

public enum LiftStrength {
    /// The window a lift's gain is measured over.
    public static let gainDays = 84
    /// Each end of that window is the best of this many days.
    static let gainSpan = 28
    /// Sets that earn a level: this recent, at most this many reps, at this RPE or harder.
    public static let levelDays = 182
    public static let levelMaxReps = 10
    public static let levelMinRPE = 8.0

    /// The parts of a day's work on a lift these figures read.
    public struct Day: Codable, Hashable, Sendable {
        public let localDate: String
        public let e1rmLb: Double?
        public let sets: [WorkSet]

        public init(localDate: String, e1rmLb: Double?, sets: [WorkSet]) {
            self.localDate = localDate
            self.e1rmLb = e1rmLb
            self.sets = sets
        }

        public init(_ exposure: LiftExposure) {
            self.init(localDate: exposure.localDate, e1rmLb: exposure.e1rmLb, sets: exposure.sets)
        }
    }

    /// The set a level comes from.
    public struct LevelSet: Codable, Hashable, Sendable {
        public let loadLb: Double
        public let reps: Int
        public let rpe: Double
        public let e1rmLb: Double
        public let localDate: String

        public init(loadLb: Double, reps: Int, rpe: Double, e1rmLb: Double, localDate: String) {
            self.loadLb = loadLb
            self.reps = reps
            self.rpe = rpe
            self.e1rmLb = e1rmLb
            self.localDate = localDate
        }
    }

    /// The highest estimated max from a set hard enough to tell; the earlier one on a tie.
    public static func levelSet(_ days: [Day], today: String) -> LevelSet? {
        let from = LocalDay.adding(-levelDays, to: today)
        var top: LevelSet?
        for day in days where day.localDate >= from && day.localDate <= today {
            for set in day.sets {
                guard let rpe = set.rpe, RPE.isValid(rpe), rpe >= levelMinRPE, set.reps <= levelMaxReps else {
                    continue
                }
                let e1rm = E1RM.epley(loadLb: set.loadLb, reps: set.reps, rir: RPE.repsInReserve(rpe))
                guard top.map({ e1rm > $0.e1rmLb }) ?? true else { continue }
                top = LevelSet(
                    loadLb: set.loadLb, reps: set.reps, rpe: rpe, e1rmLb: e1rm, localDate: day.localDate)
            }
        }
        return top
    }

    /// Percent the est. max rose over 12 weeks, to a tenth.
    public static func gainPercent(_ days: [Day], today: String) -> Double? {
        ends(days, today: today).map { roundHalfUp(($0.now / $0.then - 1) * 1000) / 10 }
    }

    /// The same in pounds, to a tenth.
    public static func gainPounds(_ days: [Day], today: String) -> Double? {
        ends(days, today: today).map { roundHalfUp(($0.now - $0.then) * 10) / 10 }
    }

    /// Both ends of the 12 weeks: the last 4 weeks' best, and the best of the 4 weeks before the 12.
    private static func ends(_ days: [Day], today: String) -> (now: Double, then: Double)? {
        let start = LocalDay.adding(1 - gainSpan, to: today)
        guard let now = best(days, start, today),
            let then = best(days, LocalDay.adding(-gainDays, to: start), LocalDay.adding(-gainDays, to: today)),
            then > 0
        else { return nil }
        return (now, then)
    }

    private static func best(_ days: [Day], _ from: String, _ to: String) -> Double? {
        days.filter { $0.localDate >= from && $0.localDate <= to }.compactMap(\.e1rmLb).max()
    }
}
