import Foundation
import Store
import Training

/// What a lift's Reps at your weights section draws, worked out once from
/// its history: the weights done most in the last six months, and for each,
/// the most reps done at it each session. More reps at the same weight is
/// progress the lifter feels, and it needs no estimate. Plain values, so
/// every state is tested without a screen.
nonisolated struct RepsAtWeight: Hashable, Sendable {
    /// One session at a weight: the most reps done at it that day.
    nonisolated struct Point: Hashable, Sendable, Identifiable {
        let id: String
        let date: Date
        let reps: Int
    }

    /// A weight and its sessions, oldest first.
    nonisolated struct Weight: Hashable, Sendable, Identifiable {
        let loadLb: Double
        let points: [Point]
        var id: Double { loadLb }

        /// The latest session's most reps.
        var latest: Int { points.last?.reps ?? 0 }

        /// Latest minus the first session in the window; nil with one session.
        var change: Int? {
            guard points.count > 1, let first = points.first else { return nil }
            return latest - first.reps
        }

        /// "↑ 3 more reps than in Jul" ("in Jul 2025" before this year), "1 fewer rep than in Jul",
        /// "Same as in Jul", or nil.
        var changeText: (text: String, up: Bool)? {
            guard let change, let first = points.first else { return nil }
            let thisYear = Calendar.current.isDate(first.date, equalTo: .now, toGranularity: .year)
            let month = first.date.formatted(
                thisYear ? .dateTime.month(.abbreviated) : .dateTime.month(.abbreviated).year())
            if change == 0 { return ("Same as in \(month)", false) }
            let size = abs(change)
            let reps = size == 1 ? "rep" : "reps"
            return change > 0
                ? ("\(size) more \(reps) than in \(month)", true) : ("\(size) fewer \(reps) than in \(month)", false)
        }
    }

    /// How far back the weights and their lines reach.
    static let months = 6
    /// Weights offered to pick from.
    static let shown = 3

    /// Heaviest first.
    let weights: [Weight]

    /// - Parameter now: today, for the six months.
    init(_ history: ExerciseHistory, now: Date = .now) {
        let start = Calendar.current.date(byAdding: .month, value: -Self.months, to: now) ?? now
        var sets: [Double: Int] = [:]
        var best: [Double: [String: (date: Date, reps: Int)]] = [:]
        for session in history.sessions where session.date >= start {
            for set in session.sets where set.type != .warmup {
                guard let load = set.loadLb, load > 0, let reps = set.reps, reps > 0 else { continue }
                sets[load, default: 0] += 1
                let old = best[load]?[session.id]?.reps ?? 0
                best[load, default: [:]][session.id] = (session.date, max(old, reps))
            }
        }
        let most = sets.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key > $1.key }.prefix(Self.shown)
        weights = most.map(\.key).sorted(by: >).map { load in
            let points = (best[load] ?? [:]).map { Point(id: $0.key, date: $0.value.date, reps: $0.value.reps) }
                .sorted { $0.date < $1.date }
            return Weight(loadLb: load, points: points)
        }
    }

    /// The weight shown first: the one with the most sessions, heavier on a tie.
    var defaultWeight: Double? {
        weights.max { ($0.points.count, $0.loadLb) < ($1.points.count, $1.loadLb) }?.loadLb
    }
}

nonisolated extension RepsAtWeight {
    /// Builds it off the main actor.
    @concurrent
    static func make(_ history: ExerciseHistory, now: Date = .now) async -> RepsAtWeight {
        RepsAtWeight(history, now: now)
    }
}
