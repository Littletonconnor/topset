// How far a lifter's effort ratings run from the truth, in reps, learned from
// what they lifted next. Ported from packages/training/src/ratingOffset.ts.
// One number per lifter, read wherever effort is judged: progression, the
// set-to-set rule, today's reading and calibration. Logged ratings never
// change. Shared fixture: rating-offset.json.

/// The lifter's rating offset: positive when sets had more reps left than
/// rated (ratings run easy), negative when fewer.
public struct RatingOffset: Codable, Hashable, Sendable {
    public var reps: Double
    /// How sure Topset is, in reps.
    public var spread: Double
    /// Sessions that taught it.
    public var sessions: Int

    public init(reps: Double, spread: Double, sessions: Int) {
        self.reps = reps
        self.spread = spread
        self.sessions = sessions
    }

    /// Ratings in this window, ending on `asOf`, teach the offset.
    public static let windowDays = 56
    static let laterDays = 28
    static let checkedRpe = 8.0
    static let maxReps = 12
    /// The offset never runs past this many reps either way.
    public static let maxOffset = 2.0
    static let minPriorSpread = 1.0
    static let sessionNoise = 1.0
    static let maxEvidence = 3.0
    static let applyFrom = 1.0
    static let applySpread = 0.5

    /// One set as the offset reads it. Warm-ups never count.
    public struct Set: Codable, Hashable, Sendable {
        public var loadLb: Double
        public var reps: Int?
        public var rpe: Double?
        public var type: String?

        public init(loadLb: Double, reps: Int?, rpe: Double?, type: String? = nil) {
            self.loadLb = loadLb
            self.reps = reps
            self.rpe = rpe
            self.type = type
        }
    }

    /// One session of one lift.
    public struct Session: Codable, Hashable, Sendable {
        public var localDate: String
        public var sets: [Set]

        public init(localDate: String, sets: [Set]) {
            self.localDate = localDate
            self.sets = sets
        }
    }

    private struct Rated {
        let date: String
        let loadLb: Double
        let reps: Int
        let rpe: Double
    }

    /// The lifter's offset from every lift's sessions (one array per lift).
    /// It starts at calibration's lean, at least a rep unsure, and moves with
    /// each session's evidence by the weighted update calibration uses,
    /// oldest first, bounded to ±2 reps.
    public static func learn(lifts: [[Session]], experience: Experience, asOf: String) -> RatingOffset {
        let from = LocalDay.adding(-(windowDays - 1), to: asOf)
        let prior = Calibrate.rirBias(
            CalibrationLifter(
                experience: experience, sex: nil, bodyweightLb: nil,
                nearFailureSessions: nearFailureDays(lifts, from: from, asOf: asOf)))
        let seen = lifts.flatMap { readings($0, from: from, asOf: asOf) }
            .sorted { $0.date == $1.date ? $0.reps < $1.reps : $0.date < $1.date }
        var mu = prior.reps
        var variance = pow2(max(prior.sd, minPriorSpread))
        for reading in seen {
            let gain = variance / (variance + pow2(sessionNoise))
            mu = max(-maxOffset, min(maxOffset, mu + gain * (reading.reps - mu)))
            variance *= 1 - gain
        }
        return RatingOffset(reps: round2(mu), spread: round2(variance.squareRoot()), sessions: seen.count)
    }

    /// The whole reps to correct ratings by: the offset once it is a rep or
    /// more and sure (spread under half a rep), else 0.
    public var applied: Double {
        guard abs(reps) >= Self.applyFrom, spread < Self.applySpread else { return 0 }
        return (reps < 0 ? -1 : 1) * abs(reps).rounded()
    }

    /// The effort a rating stands for once the offset is applied: an 8 from
    /// a lifter whose ratings run a rep easy reads as 7. RPE 6 and below and
    /// RPE 10 never move; the rest stop at 6 and 10.
    public static func corrected(_ rpe: Double, applied: Double) -> Double {
        guard applied != 0, rpe > 6, rpe < 10 else { return rpe }
        return max(6, min(10, rpe - applied))
    }

    private static func pow2(_ value: Double) -> Double { value * value }

    private static func round2(_ value: Double) -> Double { (value * 100).rounded() / 100 }

    private static func rated(_ session: Session) -> [Rated] {
        session.sets.compactMap { set in
            guard set.type != "warmup", let rpe = set.rpe, let reps = set.reps, reps >= 1, set.loadLb > 0 else {
                return nil
            }
            return Rated(date: session.localDate, loadLb: set.loadLb, reps: reps, rpe: rpe)
        }
    }

    /// What later sets say about one checked set, in reps past what its
    /// rating said was possible: a later beat says at least that many, a
    /// later set to failure at the same load says exactly how many.
    private static func evidence(_ set: Rated, later: [Rated]) -> Double? {
        let possible = Double(set.reps) + (10 - set.rpe)
        let until = LocalDay.adding(laterDays, to: set.date)
        var beat: Double?
        var failure: Double?
        for next in later where next.date > set.date && next.date <= until && next.loadLb >= set.loadLb {
            let by = Double(next.reps) - possible
            if by > 0 {
                beat = max(beat ?? 0, by)
            } else if next.rpe == 10, next.loadLb == set.loadLb {
                failure = failure.map { max($0, by) } ?? by
            }
        }
        return beat ?? failure
    }

    /// One reading per lift and session with evidence: the mean of its checked sets', clamped.
    private static func readings(_ lift: [Session], from: String, asOf: String) -> [(date: String, reps: Double)] {
        let sets = lift.flatMap(rated).filter { $0.date >= from && $0.date <= asOf }
        var dates: [String] = []
        var byDate: [String: [Double]] = [:]
        for set in sets where set.rpe >= checkedRpe && set.rpe < 10 && set.reps <= maxReps {
            guard let found = evidence(set, later: sets) else { continue }
            if byDate[set.date] == nil { dates.append(set.date) }
            byDate[set.date, default: []].append(found)
        }
        return dates.map { date in
            let found = byDate[date] ?? []
            let mean = found.reduce(0, +) / Double(max(found.count, 1))
            return (date, max(-maxEvidence, min(maxEvidence, mean)))
        }
    }

    /// Distinct days with a set at RPE 9 or 10: practice at rating effort.
    private static func nearFailureDays(_ lifts: [[Session]], from: String, asOf: String) -> Int {
        var days = Swift.Set<String>()
        for session in lifts.joined()
        where session.localDate >= from && session.localDate <= asOf && rated(session).contains(where: { $0.rpe >= 9 })
        {
            days.insert(session.localDate)
        }
        return days.count
    }
}
