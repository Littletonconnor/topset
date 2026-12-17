import Foundation
import Store
import Training

/// How the log is worked out: working sets, the arrows, the held set, the
/// rows with their Off gaps, and the shared scale.
nonisolated extension LiftLog {
    /// Working sets with a load and reps, in order.
    static func work(_ sets: [SetInput]) -> [SetInput] {
        sets.filter { $0.type != .warmup && ($0.reps ?? 0) > 0 }
    }

    /// The heaviest set, the most reps at that weight.
    static func top(_ sets: [SetInput]) -> (loadLb: Double?, reps: Int?)? {
        sets.max { ($0.loadLb ?? 0, $0.reps ?? 0) < ($1.loadLb ?? 0, $1.reps ?? 0) }.map { ($0.loadLb, $0.reps) }
    }

    /// More weight, or more reps at the same weight.
    static func beats(_ set: SetInput, _ other: SetInput?) -> Bool {
        guard let other else { return false }
        let load = set.loadLb ?? 0
        let otherLoad = other.loadLb ?? 0
        return load > otherLoad || (load == otherLoad && (set.reps ?? 0) > (other.reps ?? 0))
    }

    static func compare(_ sets: [SetInput], with before: [SetInput]?) -> [SetRow] {
        sets.enumerated().map { index, set in
            let previous = before.flatMap { index < $0.count ? $0[index] : nil }
            return SetRow(
                index: index, loadLb: set.loadLb, reps: set.reps, rpe: set.rpe,
                state: .done(beat: beats(set, previous)))
        }
    }

    /// Today's sets so far against last time's, then last time's numbers for
    /// the sets still to do: the first of them is next.
    static func today(_ logged: [SetInput], last: [SetInput]) -> [SetRow] {
        let count = max(logged.count, last.count)
        return (0..<count).map { index in
            if index < logged.count {
                let set = logged[index]
                let previous = index < last.count ? last[index] : nil
                return SetRow(
                    index: index, loadLb: set.loadLb, reps: set.reps, rpe: set.rpe,
                    state: .done(beat: beats(set, previous)))
            }
            let set = last[index]
            return SetRow(
                index: index, loadLb: set.loadLb, reps: set.reps, rpe: nil,
                state: index == logged.count ? .next : .later)
        }
    }

    /// Set 1 the same weight and reps for the latest `heldFrom` sessions or more.
    static func held(_ sessions: [[SetInput]]) -> Held? {
        guard let first = sessions.first?.first, let load = first.loadLb, let reps = first.reps else { return nil }
        let run = sessions.prefix { $0.first?.loadLb == load && $0.first?.reps == reps }.count
        return run >= heldFrom ? Held(loadLb: load, reps: reps, sessions: run) : nil
    }

    /// Newest first, `shown` sessions, with an Off row before a session that
    /// came after three weeks or more away.
    static func rows(_ sessions: [ExerciseHistory.Session], light: Set<String>, shown: Int) -> [Row] {
        var best = 0.0
        var records = Set<String>()
        for session in sessions.reversed() where !light.contains(session.id) {
            guard let e1rm = session.e1rmLb else { continue }
            if best > 0, e1rm > best { records.insert(session.id) }
            best = max(best, e1rm)
        }
        var rows: [Row] = []
        let listed = Array(sessions.prefix(shown))
        for (index, session) in listed.enumerated() {
            if index > 0 {
                let days =
                    Calendar.current.dateComponents([.day], from: session.date, to: listed[index - 1].date).day ?? 0
                if days >= 21 {
                    rows.append(
                        Row(
                            id: "off-\(session.id)", date: session.date, kind: .off(weeks: days / 7 - 1),
                            e1rmLb: nil, topLoadLb: nil, topReps: nil, isRecord: false))
                }
            }
            let isLight = light.contains(session.id)
            let top = Self.top(work(session.sets))
            rows.append(
                Row(
                    id: session.id, date: session.date, kind: isLight ? .light : .session,
                    e1rmLb: isLight ? nil : session.e1rmLb, topLoadLb: top?.loadLb, topReps: top?.reps,
                    isRecord: records.contains(session.id)))
        }
        return rows
    }

    /// The values' range, at least `minimumSpan` of their middle wide, with a little room each side.
    static func scale(_ values: [Double]) -> ClosedRange<Double> {
        guard let low = values.min(), let high = values.max() else { return 0...1 }
        let middle = (low + high) / 2
        let span = max(high - low, abs(middle) * minimumSpan, 1)
        let pad = span * 0.08
        return (middle - span / 2 - pad)...(middle + span / 2 + pad)
    }

}

nonisolated extension LiftLog {
    /// Two to four round values inside `range`, for the scale's labels: 400, 420, 440.
    static func ticks(_ range: ClosedRange<Double>) -> [Double] {
        let span = range.upperBound - range.lowerBound
        guard span > 0 else { return [] }
        let step = [1.0, 2, 2.5, 5, 10, 20, 25, 50, 100, 200, 250, 500].first { span / $0 <= 4 } ?? 1000
        let first = (range.lowerBound / step).rounded(.up) * step
        return Array(stride(from: first, through: range.upperBound, by: step))
    }
}
