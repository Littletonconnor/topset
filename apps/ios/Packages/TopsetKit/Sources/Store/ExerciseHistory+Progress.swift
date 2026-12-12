import Foundation
import Training

extension ExerciseHistory {
    /// One session on the climb: its estimate, the best estimate up to and
    /// including it, and whether it set a new best.
    public struct Step: Hashable, Sendable, Identifiable {
        public let id: String
        public let date: Date
        public let e1rmLb: Double
        public let bestLb: Double
        public let isPR: Bool
    }

    /// One session's working sets: the heaviest load and the reps of each set.
    public struct Work: Hashable, Sendable, Identifiable {
        public let id: String
        public let date: Date
        public let topLoadLb: Double
        public let reps: [Int]
        public var totalReps: Int { reps.reduce(0, +) }
    }

    /// A stretch with no session of this lift, long enough to call time off.
    public struct Gap: Hashable, Sendable {
        public let start: Date
        public let end: Date
    }

    /// Oldest first, from a date on. The best and the PR flags count every
    /// session ever, so a window that opens mid-climb starts at the real best.
    /// The first session of all is never a PR: there was nothing to beat.
    public func steps(since start: Date) -> [Step] {
        var best: Double?
        var all: [Step] = []
        for session in sessions.reversed() {
            guard let e1rm = session.e1rmLb else { continue }
            let isPR = best.map { e1rm > $0 } ?? false
            best = max(best ?? e1rm, e1rm)
            all.append(Step(id: session.id, date: session.date, e1rmLb: e1rm, bestLb: best ?? e1rm, isPR: isPR))
        }
        return all.filter { $0.date >= start }
    }

    /// Oldest first, from a date on: sessions with at least one loaded working set.
    public func work(since start: Date) -> [Work] {
        sessions.reversed().filter { $0.date >= start }.compactMap { session in
            let working = session.sets.filter { $0.type != .warmup && ($0.reps ?? 0) > 0 }
            guard let top = working.compactMap(\.loadLb).max(), top > 0 else { return nil }
            return Work(id: session.id, date: session.date, topLoadLb: top, reps: working.compactMap(\.reps))
        }
    }

    /// Breaks of at least `days` between consecutive sessions, oldest first.
    public static func gaps(_ dates: [Date], atLeast days: Int = 21) -> [Gap] {
        let sorted = dates.sorted()
        return zip(sorted, sorted.dropFirst()).compactMap { from, to in
            to.timeIntervalSince(from) >= Double(days) * 86_400 ? Gap(start: from, end: to) : nil
        }
    }
}
