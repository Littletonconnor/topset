import Foundation
import Training

/// One exercise across every finished workout: the figures the Exercise
/// screen charts. Plain values, built off the main thread from the database
/// (`ExerciseHistoryQuery`), so scrolling the chart never waits on a fetch.
public struct ExerciseHistory: Hashable, Sendable {
    /// One workout's sets of this exercise.
    public struct Session: Hashable, Sendable, Identifiable {
        public let id: String
        public let date: Date
        /// Logged sets, warm-ups included, in order.
        public let sets: [SetInput]
        public let e1rmLb: Double?
        /// The set the estimate came from, "185 × 8 @ 8".
        public let bestSetText: String?
        public let topSetLb: Double?
        public let tonnageLb: Double

        /// "185 × 8, 8, 8 @ 8": working sets the house way.
        public var text: String {
            Prefill.lastTimeText(sets)
                ?? sets.filter { $0.type != .warmup }.map(PersonalBest.setText).joined(
                    separator: ", ")
        }
    }

    /// What the chart plots.
    public enum Metric: String, CaseIterable, Hashable, Sendable {
        case e1rm
        case topSet
        case tonnage
    }

    /// The heaviest load lifted for at least so many reps.
    public struct RepMax: Hashable, Sendable, Identifiable {
        public let reps: Int
        public let loadLb: Double
        public let date: Date
        public var id: Int { reps }
    }

    public struct Point: Hashable, Sendable, Identifiable {
        public let date: Date
        public let value: Double
        public var id: Date { date }
    }

    /// Newest first.
    public let sessions: [Session]

    public init(sessions: [Session]) {
        self.sessions = sessions.sorted { $0.date > $1.date }
    }

    /// Builds the figures for each workout's sets.
    public init(_ workouts: [(id: String, date: Date, sets: [SetInput])], traits: ExerciseTraits) {
        self.init(
            sessions: workouts.map { workout in
                let work = workout.sets.filter { $0.type != .warmup }
                let best = E1RM.best(work, tracking: traits.tracking, loadingType: traits.loadingType)
                return Session(
                    id: workout.id,
                    date: workout.date,
                    sets: workout.sets,
                    e1rmLb: best?.e1rmLb,
                    bestSetText: best.map { PersonalBest.setText(work[$0.setIndex]) },
                    topSetLb: SetMath.topSet(work, traits)?.loadLb,
                    tonnageLb: work.reduce(0) { $0 + SetMath.tonnage($1, traits) }
                )
            })
    }

    /// The latest session with an estimate: the big number.
    public var latest: Session? { sessions.first { $0.e1rmLb != nil } }

    /// The best estimate ever, to mark a PR.
    public var bestE1RMLb: Double? { sessions.compactMap(\.e1rmLb).max() }

    /// Oldest first, from a date on.
    public func points(_ metric: Metric, since start: Date) -> [Point] {
        sessions.reversed().filter { $0.date >= start }.compactMap { session in
            let value: Double? =
                switch metric {
                case .e1rm: session.e1rmLb
                case .topSet: session.topSetLb
                case .tonnage: session.tonnageLb > 0 ? session.tonnageLb : nil
                }
            return value.map { Point(date: session.date, value: $0) }
        }
    }

    /// Last minus first over the window; nil with fewer than two points.
    public func change(_ metric: Metric, since start: Date) -> Double? {
        let points = points(metric, since: start)
        guard points.count > 1, let first = points.first, let last = points.last else { return nil }
        return last.value - first.value
    }

    /// The heaviest load for at least 1, 3, 5, 8, 10 and 12 reps.
    public func repMaxes(_ targets: [Int] = [1, 3, 5, 8, 10, 12]) -> [RepMax] {
        targets.compactMap { target in
            var best: RepMax?
            for session in sessions {
                for set in session.sets where set.type != .warmup {
                    guard let reps = set.reps, reps >= target, let load = set.loadLb else { continue }
                    if best.map({ load > $0.loadLb }) ?? true {
                        best = RepMax(reps: target, loadLb: load, date: session.date)
                    }
                }
            }
            return best
        }
    }
}
