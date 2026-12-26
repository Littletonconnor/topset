// A lift's pace: how fast its best set's e1RM climbs, in percent a week. The
// median of the slopes between every pair of recent sessions, blended with a
// prior by experience and lift kind until the log holds enough sessions.
// Sessions before the last break of more than 2 weeks don't count.
// Ported from packages/training/src/progression/pace.ts; both run pace.json.

public struct PacePoint: Codable, Hashable, Sendable {
    public var localDate: String
    /// The best e1RM of that session's working sets.
    public var e1rmLb: Double

    public init(localDate: String, e1rmLb: Double) {
        self.localDate = localDate
        self.e1rmLb = e1rmLb
    }
}

public struct Pace: Codable, Hashable, Sendable {
    public enum Source: String, Codable, Sendable {
        case prior, log
    }

    /// Percent of e1RM a week, to the hundredth. Negative when the lift is sliding.
    public var pctPerWeek: Double
    /// The same in pounds at the latest e1RM, to the tenth; nil with no sessions.
    public var lbPerWeek: Double?
    /// Sessions since the last break that the pace read.
    public var sessions: Int
    public var source: Source

    /// Pace reads at most this many recent sessions.
    public static let maxSessions = 10
    /// Under this many sessions since the last break, pace is the prior alone.
    public static let minSessions = 3
    /// The prior counts as this many sessions when blended with the log.
    public static let priorSessions = 4
    /// A gap longer than this many days starts a new run.
    public static let breakDays = 14

    /// Percent a week a compound lift is expected to climb. Isolation lifts climb half as fast.
    public static func prior(_ experience: Experience, _ mechanic: Mechanic) -> Double {
        let pct: Double
        switch experience {
        case .new: pct = 1.5
        case .intermediate: pct = 0.5
        case .advanced: pct = 0.25
        }
        return mechanic == .isolation ? pct / 2 : pct
    }

    /// Points since the last break, newest first, at most `maxSessions`.
    public static func run(_ points: [PacePoint]) -> [PacePoint] {
        var run: [PacePoint] = []
        for point in points {
            if let newer = run.last, LocalDay.daysBetween(point.localDate, newer.localDate) > breakDays { break }
            run.append(point)
            if run.count == maxSessions { break }
        }
        return run
    }

    /// The pace of one lift from its recent sessions, most recent first.
    public static func of(_ points: [PacePoint], experience: Experience, mechanic: Mechanic) -> Pace {
        let run = run(points)
        let prior = prior(experience, mechanic)
        let latest = run.first?.e1rmLb
        func inLb(_ pct: Double) -> Double? { latest.map { rounded(pct / 100 * $0, 1) } }
        let slopes = slopes(run)
        guard run.count >= minSessions, !slopes.isEmpty else {
            return Pace(pctPerWeek: prior, lbPerWeek: inLb(prior), sessions: run.count, source: .prior)
        }
        let own = median(slopes) / median(run.map(\.e1rmLb)) * 100
        let weight = Double(run.count) / Double(run.count + priorSessions)
        let pct = rounded(weight * own + (1 - weight) * prior, 2)
        return Pace(pctPerWeek: pct, lbPerWeek: inLb(pct), sessions: run.count, source: .log)
    }

    /// The lift's own pace before the prior is blended in, percent a week to
    /// the hundredth; nil under 3 sessions.
    public static func own(_ points: [PacePoint]) -> Double? {
        let run = run(points)
        let slopes = slopes(run)
        guard run.count >= minSessions, !slopes.isEmpty else { return nil }
        return rounded(median(slopes) / median(run.map(\.e1rmLb)) * 100, 2)
    }

    static func slopes(_ run: [PacePoint]) -> [Double] {
        guard let oldest = run.last?.localDate else { return [] }
        let day = run.map { LocalDay.daysBetween(oldest, $0.localDate) }
        var slopes: [Double] = []
        for newer in run.indices {
            for older in run.indices where older > newer {
                let days = day[newer] - day[older]
                if days > 0 { slopes.append((run[newer].e1rmLb - run[older].e1rmLb) * 7 / Double(days)) }
            }
        }
        return slopes
    }

    public static func median(_ values: [Double]) -> Double {
        let sorted = values.sorted()
        let mid = sorted.count / 2
        guard !sorted.isEmpty else { return 0 }
        return sorted.count % 2 == 1 ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2
    }

    /// x to `places` decimals, half away from zero.
    static func rounded(_ value: Double, _ places: Int) -> Double {
        var factor = 1.0
        for _ in 0..<places { factor *= 10 }
        return (value * factor).rounded() / factor
    }
}

extension NextTargetInput {
    /// This slot's pace from its own history, for `pacePctPerWeek`: nil while it
    /// rests on the prior. Deload weeks are left out.
    public func historyPace(experience: Experience, mechanic: Mechanic) -> Double? {
        let points = history.filter { !$0.deload }.compactMap { exposure in
            DoubleProgression.bestE1rm(self, exposure).map { PacePoint(localDate: exposure.localDate, e1rmLb: $0) }
        }
        let found = Pace.of(points, experience: experience, mechanic: mechanic)
        return found.source == .log ? found.pctPerWeek : nil
    }
}
