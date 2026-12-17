import Foundation
import Store
import Training

/// What a lift's Records tab draws, worked out once from its history: the
/// three numbers people quote, the best weight at each rep count now against
/// a year ago, the record nearest to falling, and how often each top weight
/// was lifted. Plain values, so every state is tested without a screen.
nonisolated struct LiftBests: Hashable, Sendable {
    /// Est. max, heaviest set and sessions.
    nonisolated struct Top: Hashable, Sendable {
        let e1rmLb: Double
        /// "335 × 7", the set the estimate came from.
        let e1rmSet: String
        let e1rmDate: Date
        let heaviestLb: Double
        let heaviestReps: Int
        let heaviestDate: Date
        /// Sessions this calendar year, or every session when the lift is newer than that.
        let sessions: Int
        let sessionsAreThisYear: Bool
        /// "Nov 16" for each date, built once.
        let e1rmDay: String
        let heaviestDay: String
    }

    /// The heaviest weight done for exactly `reps`, now and a year ago.
    nonisolated struct RepRow: Hashable, Sendable, Identifiable {
        let reps: Int
        let loadLb: Double
        /// The first day that weight was done for that many reps.
        let date: Date
        /// The best for that count a year ago; nil when it hadn't been done by then.
        let yearAgoLb: Double?
        /// Set in the last five weeks: gold, and the word New.
        let isNew: Bool
        /// "New · Nov 16", or "Oct 12, 2025" from an earlier year; built once.
        let dateText: String
        var id: Int { reps }
    }

    /// One more rep at a weight already lifted, where that beats the best for the count.
    nonisolated struct Next: Hashable, Sendable {
        let loadLb: Double
        let reps: Int
        /// The best for that many reps or more now; nil when never done.
        let bestLb: Double?
    }

    /// A top weight: how many working sets, the most reps, and when last.
    nonisolated struct Weight: Hashable, Sendable, Identifiable {
        let loadLb: Double
        let sets: Int
        let bestReps: Int
        let last: Date
        var id: Double { loadLb }
        /// "last Dec 7", built once.
        var lastText: String = ""
    }

    /// Rep counts with a row: a record past 12 reps is endurance, not strength.
    static let reps = 1...12
    /// A record this recent is new.
    static let newDays = 35
    /// Top weights listed in Your top weights.
    static let weightsShown = 4

    let top: Top?
    let rows: [RepRow]
    let next: Next?
    let weights: [Weight]
    /// The scale the rows share.
    let scale: ClosedRange<Double>

    /// - Parameter now: today, for "a year ago" and this year's sessions.
    init(_ history: ExerciseHistory, now: Date = .now) {
        let calendar = Calendar.current
        let sessions = history.sessions.reversed().map { (date: $0.date, sets: LiftLog.work($0.sets)) }
        let sets = sessions.flatMap { session in
            session.sets.compactMap { set -> (date: Date, load: Double, reps: Int)? in
                guard let load = set.loadLb, let reps = set.reps, load > 0 else { return nil }
                return (session.date, load, reps)
            }
        }
        if let estimate = history.sessions.filter({ $0.e1rmLb != nil }).max(by: { ($0.e1rmLb ?? 0) < ($1.e1rmLb ?? 0) }
        ),
            let e1rm = estimate.e1rmLb, let heaviest = sets.max(by: { ($0.load, $0.reps) < ($1.load, $1.reps) })
        {
            let year = calendar.component(.year, from: now)
            let thisYear = history.sessions.filter { calendar.component(.year, from: $0.date) == year }.count
            let first = history.sessions.last?.date ?? now
            let newer = calendar.component(.year, from: first) == year
            top = Top(
                e1rmLb: e1rm, e1rmSet: estimate.bestSet.map(Self.setText) ?? "", e1rmDate: estimate.date,
                heaviestLb: heaviest.load, heaviestReps: heaviest.reps, heaviestDate: heaviest.date,
                sessions: newer ? history.sessions.count : thisYear, sessionsAreThisYear: !newer,
                e1rmDay: estimate.date.formatted(.dateTime.month(.abbreviated).day()),
                heaviestDay: heaviest.date.formatted(.dateTime.month(.abbreviated).day()))
        } else {
            top = nil
        }
        let yearAgo = calendar.date(byAdding: .year, value: -1, to: now) ?? now
        let latest = history.sessions.first?.date ?? now
        var best: [Int: (load: Double, date: Date)] = [:]
        var then: [Int: Double] = [:]
        for set in sets where Self.reps.contains(set.reps) {
            if set.load > best[set.reps]?.load ?? 0 { best[set.reps] = (set.load, set.date) }
            if set.date <= yearAgo, set.load > then[set.reps] ?? 0 { then[set.reps] = set.load }
        }
        rows = best.keys.sorted().compactMap { reps in
            guard let now = best[reps] else { return nil }
            let fresh = calendar.dateComponents([.day], from: now.date, to: latest).day ?? 0
            let isNew = fresh < Self.newDays
            let sameYear = calendar.isDate(now.date, equalTo: latest, toGranularity: .year)
            let day = now.date.formatted(
                sameYear ? .dateTime.month(.abbreviated).day() : .dateTime.month(.abbreviated).day().year())
            return RepRow(
                reps: reps, loadLb: now.load, date: now.date, yearAgoLb: then[reps], isNew: isNew,
                dateText: isNew ? "New · \(day)" : day)
        }
        next = Self.next(rows)
        var byLoad: [Double: Weight] = [:]
        for set in sets {
            let old = byLoad[set.load]
            byLoad[set.load] = Weight(
                loadLb: set.load, sets: (old?.sets ?? 0) + 1, bestReps: max(old?.bestReps ?? 0, set.reps),
                last: max(old?.last ?? .distantPast, set.date))
        }
        weights = byLoad.values.sorted { $0.loadLb > $1.loadLb }.prefix(Self.weightsShown).map { weight in
            var named = weight
            named.lastText = "last \(weight.last.formatted(.dateTime.month(.abbreviated).day()))"
            return named
        }
        scale = LiftLog.scale(rows.map(\.loadLb) + rows.compactMap(\.yearAgoLb))
    }

    /// The record to chase: one more rep at the heaviest weight where that beats the best for the count.
    static func next(_ rows: [RepRow]) -> Next? {
        rows.compactMap { row -> Next? in
            let target = row.reps + 1
            guard Self.reps.contains(target) else { return nil }
            let best = rows.filter { $0.reps >= target }.map(\.loadLb).max()
            guard (best ?? 0) < row.loadLb else { return nil }
            return Next(loadLb: row.loadLb, reps: target, bestLb: best)
        }
        .max { ($0.loadLb, $0.reps) < ($1.loadLb, $1.reps) }
    }

    static func setText(_ set: SetInput) -> String {
        "\(set.loadLb.map { loadText($0) } ?? "–") × \(set.reps ?? 0)"
    }

    /// "Up 40 lb at every rep count in a year.", "Up 10 to 40 lb …", or nil
    /// when no row has a year-ago best.
    var yearText: String? {
        let gains = rows.compactMap { row in row.yearAgoLb.map { row.loadLb - $0 } }
        guard let low = gains.min(), let high = gains.max(), high > 0 else { return nil }
        let every = gains.count == rows.count ? "every rep count" : "\(gains.count) rep counts"
        if low == high { return "Up \(loadLabel(high)) at \(every) in a year." }
        return "Up \(loadText(max(low, 0))) to \(loadLabel(high)) at \(every) in a year."
    }

    /// "Next record: 335 × 8. Your best for 8 is 325."
    var nextText: (title: String, detail: String)? {
        guard let next else { return nil }
        let detail =
            next.bestLb.map { "Your best for \(next.reps) is \(loadText($0))." } ?? "Your first set of \(next.reps)."
        return ("Next record: \(loadText(next.loadLb)) × \(next.reps)", detail)
    }
}

nonisolated extension LiftBests {
    /// Builds the bests off the main actor.
    @concurrent
    static func make(_ history: ExerciseHistory) async -> LiftBests {
        LiftBests(history)
    }
}
