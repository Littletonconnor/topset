import Foundation
import Store
import Training

/// How the curve is worked out: the working sets, the bests at each rep
/// count, the grey dots, the comparison sentence and the weight axis.
nonisolated extension StrengthCurve {
    /// One loaded working set and its day.
    struct Lifted: Hashable, Sendable {
        let date: Date
        let loadLb: Double
        let reps: Int
    }

    /// Every loaded working set of the lift's working sessions, oldest first. Light sessions stay out.
    static func sets(_ history: ExerciseHistory) -> [Lifted] {
        let light = history.lightIDs
        return history.sessions.reversed().filter { !light.contains($0.id) }.flatMap { session in
            session.sets.compactMap { set -> Lifted? in
                guard set.type != .warmup, let load = set.loadLb, load > 0, let reps = set.reps, reps > 0 else {
                    return nil
                }
                return Lifted(date: session.date, loadLb: load, reps: reps)
            }
        }
    }

    /// The heaviest weight at each rep count on the curve. New: it beat an
    /// earlier best for the count on or after `newSince`.
    static func bests(_ sets: [Lifted], newSince: Date) -> [Point] {
        var best: [Int: (load: Double, isNew: Bool)] = [:]
        for set in sets where reps.contains(set.reps) {
            guard let old = best[set.reps] else {
                best[set.reps] = (set.loadLb, false)
                continue
            }
            if set.loadLb > old.load { best[set.reps] = (set.loadLb, set.date >= newSince) }
        }
        return best.keys.sorted().compactMap { count in
            best[count].map { Point(reps: count, loadLb: $0.load, isNew: $0.isNew) }
        }
    }

    /// Sets grouped by weight and rep count.
    static func cloud(_ sets: [Lifted]) -> [Cloud] {
        var counts: [Cloud.Key: Int] = [:]
        for set in sets where reps.contains(set.reps) {
            counts[Cloud.Key(reps: set.reps, loadLb: set.loadLb), default: 0] += 1
        }
        return counts.map { Cloud(reps: $0.key.reps, loadLb: $0.key.loadLb, sets: $0.value) }
            .sorted { ($0.reps, $0.loadLb) < ($1.reps, $1.loadLb) }
    }

    /// "Up 10 to 20 lb at each rep count in 6 months.", "Level at each rep
    /// count in a year.", or nil when no rep count was done both then and now.
    static func compare(now: [Point], then: [Point], span: String) -> (words: String, up: Bool)? {
        let old = Dictionary(uniqueKeysWithValues: then.map { ($0.reps, $0.loadLb) })
        let gains = now.compactMap { point in old[point.reps].map { point.loadLb - $0 } }
        guard let low = gains.min(), let high = gains.max() else { return nil }
        let counts = gains.count == now.count ? "each rep count" : "\(gains.count) rep counts"
        guard high > 0 else { return ("Level at \(counts) \(span).", false) }
        if low == high || low <= 0 { return ("Up to \(loadLabel(high)) at \(counts) \(span).", true) }
        return ("Up \(loadText(low)) to \(loadLabel(high)) at \(counts) \(span).", true)
    }

    /// The record to chase: one more rep at the heaviest weight where that beats the best for the count.
    static func next(_ bests: [Point]) -> Next? {
        bests.compactMap { point -> Next? in
            let target = point.reps + 1
            guard reps.contains(target) else { return nil }
            let best = bests.filter { $0.reps >= target }.map(\.loadLb).max()
            guard (best ?? 0) < point.loadLb else { return nil }
            return Next(loadLb: point.loadLb, reps: target, bestLb: best)
        }
        .max { ($0.loadLb, $0.reps) < ($1.loadLb, $1.reps) }
    }

    /// The heaviest weights, heaviest first: sets at each, the most reps, when last.
    static func weights(_ sets: [Lifted]) -> [Weight] {
        var byLoad: [Double: (sets: Int, reps: Int, last: Date)] = [:]
        for set in sets {
            let old = byLoad[set.loadLb]
            let last = max(old?.last ?? set.date, set.date)
            byLoad[set.loadLb] = ((old?.sets ?? 0) + 1, max(old?.reps ?? 0, set.reps), last)
        }
        return byLoad.keys.sorted(by: >).prefix(weightsShown).compactMap { load in
            byLoad[load].map {
                Weight(
                    loadLb: load, sets: $0.sets, bestReps: $0.reps, last: $0.last,
                    lastText: "last \($0.last.formatted(.dateTime.month(.abbreviated).day()))")
            }
        }
    }

    /// The loads' range with room above for the est. max label and below for the lightest dot.
    static func range(_ loads: [Double]) -> ClosedRange<Double> {
        guard let low = loads.min(), let high = loads.max() else { return 0...1 }
        let pad = max((high - low) * 0.08, high * 0.02, 1)
        return (low - pad)...(high + pad)
    }
}

nonisolated extension StrengthCurve.Cloud {
    struct Key: Hashable {
        let reps: Int
        let loadLb: Double
    }
}

nonisolated extension StrengthCurve.Compare {
    /// The segment's label: "3M".
    var label: String {
        switch self {
        case .threeMonths: "3M"
        case .sixMonths: "6M"
        case .year: "1Y"
        case .twoYears: "2Y"
        case .first: String(localized: "First")
        }
    }

    /// The grey line's name: "A year ago".
    var legend: String {
        switch self {
        case .threeMonths: String(localized: "3 months ago")
        case .sixMonths: String(localized: "6 months ago")
        case .year: String(localized: "A year ago")
        case .twoYears: String(localized: "2 years ago")
        case .first: String(localized: "Your first month")
        }
    }

    /// The sentence's span: "in 6 months".
    var span: String {
        switch self {
        case .threeMonths: String(localized: "in 3 months")
        case .sixMonths: String(localized: "in 6 months")
        case .year: String(localized: "in a year")
        case .twoYears: String(localized: "in 2 years")
        case .first: String(localized: "since your first month")
        }
    }

    /// The last day whose sets count as then. Your first month ends four weeks after the first session.
    func date(now: Date, first: Date, calendar: Calendar) -> Date {
        let back: (Calendar.Component, Int) =
            switch self {
            case .threeMonths: (.month, -3)
            case .sixMonths: (.month, -6)
            case .year: (.year, -1)
            case .twoYears: (.year, -2)
            case .first: (.day, 28)
            }
        let from = self == .first ? first : now
        return calendar.date(byAdding: back.0, value: back.1, to: from) ?? from
    }
}
