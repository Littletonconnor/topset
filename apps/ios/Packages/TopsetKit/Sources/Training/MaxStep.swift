import Foundation

/// How the max a program takes its percents of moves once a stretch of weeks
/// is over: up when every rep was made, the same after a miss, and 5% down
/// after a miss two stretches running at the same max. A lift whose heaviest
/// week wasn't trained says nothing either way, so its max stays.
public struct MaxStep: Hashable, Sendable {
    public enum Reason: Hashable, Sendable {
        /// Every rep made.
        case made
        /// Reps came up short, or the weight was lighter than planned, first in this week of the program.
        case missed(week: Int)
        /// Missed two stretches running.
        case stuck(week: Int)
        /// The heaviest week wasn't trained.
        case notDone
    }

    /// One workout of the lift at a percent.
    public struct Session: Hashable, Sendable {
        /// The program's week it fell in.
        public var week: Int
        /// The max its percent was of.
        public var maxLb: Double
        public var loadLb: Double
        public var reps: Int
        /// Every set logged; warm-ups are left out here.
        public var sets: [SetInput]
        /// What each of those sets was planned at, on a lift whose sets differ; empty when all are the same.
        public var planned: [Planned]

        /// One set as the program wrote it.
        public struct Planned: Hashable, Sendable {
            public var loadLb: Double
            public var reps: Int

            public init(loadLb: Double, reps: Int) {
                self.loadLb = loadLb
                self.reps = reps
            }
        }

        public init(
            week: Int, maxLb: Double, loadLb: Double, reps: Int, sets: [SetInput], planned: [Planned] = []
        ) {
            self.planned = planned
            self.week = week
            self.maxLb = maxLb
            self.loadLb = loadLb
            self.reps = reps
            self.sets = sets.filter { $0.type != .warmup }
        }

        /// A set short of its reps, or one done lighter than planned. One done heavier is
        /// short only when it was worth less than the plan: 285 × 2 is as good as 275 × 3.
        var isMissed: Bool {
            sets.enumerated().contains { index, set in
                let plan = planned.indices.contains(index) ? planned[index] : Planned(loadLb: loadLb, reps: reps)
                let load = set.loadLb ?? 0
                guard let reps = set.reps, reps > 0, load >= plan.loadLb - 0.5 else { return plan.reps > 0 }
                guard load > plan.loadLb + 0.5 else { return reps < plan.reps }
                return E1RM.epley(loadLb: load, reps: reps, rir: 0)
                    < E1RM.epley(loadLb: plan.loadLb, reps: plan.reps, rir: 0)
            }
        }

        /// The set that went furthest past its reps at the planned weight.
        var pastPlan: Extra? {
            sets.filter { ($0.reps ?? 0) > reps && ($0.loadLb ?? 0) >= loadLb - 0.5 }
                .max { ($0.reps ?? 0) < ($1.reps ?? 0) }
                .map { Extra(loadLb: $0.loadLb ?? loadLb, reps: $0.reps ?? reps, planned: reps) }
        }
    }

    /// "265 × 5 when the program asked for 3".
    public struct Extra: Hashable, Sendable {
        public var loadLb: Double
        public var reps: Int
        public var planned: Int
    }

    /// How far a max moves and what it is rounded down to after a drop, in pounds.
    public struct Size: Hashable, Sendable {
        public var up: Double
        public var round: Double

        public init(up: Double, round: Double) {
            self.up = up
            self.round = round
        }
    }

    static let drop = 0.05

    public var from: Double
    public var to: Double
    public var reason: Reason
    /// Extra reps in the heaviest week: a best to beat, never a bigger step.
    public var pastPlan: Extra?

    /// - Parameters:
    ///   - sessions: the stretch's workouts of the lift, its deload week left out.
    ///   - heaviest: the program's week that asked for the most.
    ///   - before: the workouts of the stretch before it.
    public init(maxLb: Double, size: Size, sessions: [Session], heaviest: Int, before: [Session] = []) {
        from = maxLb
        let last = sessions.filter { $0.week == heaviest && !$0.sets.isEmpty }
        pastPlan = last.compactMap(\.pastPlan).max { $0.reps < $1.reps }
        if let missed = sessions.filter(\.isMissed).min(by: { $0.week < $1.week }) {
            let again = before.contains { $0.isMissed && abs($0.maxLb - maxLb) < 0.5 }
            reason = again ? .stuck(week: missed.week) : .missed(week: missed.week)
            to = again ? Self.down(maxLb * (1 - Self.drop), to: size.round) : maxLb
        } else if last.isEmpty {
            reason = .notDone
            to = maxLb
        } else {
            reason = .made
            to = maxLb + size.up
        }
    }

    /// Rounded down to a multiple, with room for a kilogram's odd pounds.
    public static func down(_ lb: Double, to multiple: Double) -> Double {
        ((lb / multiple) + 0.001).rounded(.down) * multiple
    }
}
