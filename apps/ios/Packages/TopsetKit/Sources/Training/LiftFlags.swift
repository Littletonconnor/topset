// Weekly flags on a lift: a stall, judged on the last three calendar weeks up
// to a date, and RPE drift, judged on the lift's last three sessions in the
// last eight weeks. Ported from packages/training/src/flags.ts.

public struct LiftFlags: Codable, Hashable, Sendable {
    public var stall: Bool
    public var rpeDrift: Bool

    /// The flags look back this many calendar weeks, the current one included.
    public static let weeks = 3
    /// Both flags need at least this many sessions in the window.
    public static let minExposures = 3
    /// RPE drift: the same load and reps rated at least this much harder.
    static let driftRPE = 1.0
    /// RPE drift reads the lift's last this many sessions…
    static let driftSessions = 3
    /// …from at most this many calendar weeks back, the current one included.
    static let driftWeeks = 8

    public init(_ exposures: [LiftExposure], asOf: String) {
        stall = Self.isStalled(Self.window(exposures, asOf: asOf))
        rpeDrift = Self.hasRPEDrift(Self.driftWindow(exposures, asOf: asOf))
    }

    /// Exposures in the window that ends on `asOf`.
    static func window(_ exposures: [LiftExposure], asOf: String) -> [LiftExposure] {
        exposures.within(LocalDay.adding(-7 * (weeks - 1), to: LocalDay.weekStart(asOf)), asOf)
    }

    /// The lift's last sessions for drift: up to `driftSessions`, within `driftWeeks`.
    static func driftWindow(_ exposures: [LiftExposure], asOf: String) -> [LiftExposure] {
        Array(
            exposures.within(LocalDay.adding(-7 * (driftWeeks - 1), to: LocalDay.weekStart(asOf)), asOf)
                .suffix(driftSessions))
    }

    /// At least 3 sessions with an e1RM in the window and no e1RM PR among them.
    static func isStalled(_ window: [LiftExposure]) -> Bool {
        let rated = window.filter { $0.e1rmLb != nil }
        guard rated.count >= minExposures else { return false }
        return !rated.contains { $0.prs.contains { $0.kind == .e1rm } }
    }

    /// The same load × reps, in 3+ sessions, rated steadily harder by 1 RPE or more.
    static func hasRPEDrift(_ window: [LiftExposure]) -> Bool {
        var order: [String] = []
        var series: [String: [Double]] = [:]
        for exposure in window {
            for (key, rpe) in easiestRPE(exposure) {
                if series[key] == nil { order.append(key) }
                series[key, default: []].append(rpe)
            }
        }
        return order.contains { drifts(series[$0] ?? []) }
    }

    /// Per session, the easiest RPE given to each load × reps.
    private static func easiestRPE(_ exposure: LiftExposure) -> [(String, Double)] {
        var result: [(String, Double)] = []
        for set in exposure.sets {
            guard let rpe = set.rpe else { continue }
            let key = "\(set.loadLb)x\(set.reps)"
            if let index = result.firstIndex(where: { $0.0 == key }) {
                result[index].1 = min(result[index].1, rpe)
            } else {
                result.append((key, rpe))
            }
        }
        return result
    }

    /// Ratings never got easier and the last is at least 1 RPE above the first.
    private static func drifts(_ ratings: [Double]) -> Bool {
        guard let first = ratings.first, let last = ratings.last, ratings.count >= minExposures else { return false }
        for index in 1..<ratings.count where ratings[index] < ratings[index - 1] {
            return false
        }
        return last - first >= driftRPE
    }
}
