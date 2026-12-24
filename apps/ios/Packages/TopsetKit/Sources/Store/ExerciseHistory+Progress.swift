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
        /// The best estimate of this session and the two before it: what the
        /// strength line draws, since one day's estimate swings a few percent.
        public let trendLb: Double
        /// The session whose estimate `trendLb` is: this one or one of the
        /// two before it.
        public let trendID: String
        public let trendDate: Date
    }

    /// A stretch with no session of this lift, long enough to call time off.
    public struct Gap: Hashable, Sendable {
        public let start: Date
        public let end: Date
    }

    /// Oldest first, from a date on. The best and the PR flags count every
    /// session ever, so a window that opens mid-climb starts at the real best.
    /// The first session of all is never a PR: there was nothing to beat.
    /// A light session (`lightIDs`) stays in the history but off the line.
    public func steps(since start: Date) -> [Step] {
        let light = lightIDs
        var best: Double?
        var recent: [(id: String, date: Date, e1rm: Double)] = []
        var all: [Step] = []
        for session in sessions.reversed() where !light.contains(session.id) {
            guard let e1rm = session.e1rmLb else { continue }
            let isPR = best.map { e1rm > $0 } ?? false
            best = max(best ?? e1rm, e1rm)
            recent = Array((recent + [(session.id, session.date, e1rm)]).suffix(Self.trendWindow))
            // The latest of equal bests, so a tie reads as the newer session.
            let source = recent.reversed().max { $0.e1rm < $1.e1rm } ?? (session.id, session.date, e1rm)
            all.append(
                Step(
                    id: session.id, date: session.date, e1rmLb: e1rm, bestLb: best ?? e1rm, isPR: isPR,
                    trendLb: source.e1rm, trendID: source.id, trendDate: source.date))
        }
        return all.filter { $0.date >= start }
    }

    /// A change in estimated strength smaller than this share of the weight is a day's swing.
    public static let levelShare = 0.04

    /// Sessions the strength line takes its best from.
    public static let trendWindow = 3

    /// A session's top working set under this share of the heaviest top set
    /// near it is light: warm-ups alone, a test, a deload.
    public static let lightShare = 0.6

    /// Sessions on each side a session is measured against, so a long climb
    /// (100 to 200 lb over months) keeps its early sessions.
    public static let lightNeighbours = 2

    /// Sessions far lighter than the ones around them, such as a few warm-up
    /// sets logged on their own. They stay in the history and its sessions,
    /// but out of the strength line and its change, so one
    /// short session never reads as a collapse or a leap.
    public var lightIDs: Set<String> {
        let tops = sessions.compactMap { session in session.topSetLb.map { (id: session.id, lb: $0) } }
        guard tops.count > 1 else { return [] }
        return Set(
            tops.indices.filter { index in
                let near = max(0, index - Self.lightNeighbours)...min(tops.count - 1, index + Self.lightNeighbours)
                let heaviest = near.filter { $0 != index }.map { tops[$0].lb }.max() ?? 0
                return tops[index].lb < heaviest * Self.lightShare
            }.map { tops[$0].id })
    }

    /// Breaks of at least `days` between consecutive sessions, oldest first.
    public static func gaps(_ dates: [Date], atLeast days: Int = 21) -> [Gap] {
        let sorted = dates.sorted()
        return zip(sorted, sorted.dropFirst()).compactMap { from, to in
            to.timeIntervalSince(from) >= Double(days) * 86_400 ? Gap(start: from, end: to) : nil
        }
    }
}
