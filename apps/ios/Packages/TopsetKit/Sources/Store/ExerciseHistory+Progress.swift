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

        public init(id: String, date: Date, topLoadLb: Double, reps: [Int]) {
            self.id = id
            self.date = date
            self.topLoadLb = topLoadLb
            self.reps = reps
        }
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

extension ExerciseHistory {
    /// Everything the Exercise screen draws for one window, worked out once
    /// off the main actor when the history loads or the window changes, so
    /// drawing only reads.
    public struct Figures: Hashable, Sendable {
        public let steps: [Step]
        public let work: [Work]
        public let sharedDayIDs: Set<String>
        /// The best estimate ever, which picks the next milestone.
        public let bestLb: Double?
        /// Breaks of three weeks or more inside the window.
        public let gaps: [Gap]
        /// Each step's best set, as "250 × 4 @ 9", by session id.
        public let bestSets: [String: String]
        /// The lowest session estimate and the highest best so far in the window.
        public let lowLb: Double
        public let highLb: Double
        /// Whether the window covers more than about two months.
        public let isLong: Bool
        /// A hold's, carry's or cardio's best per session in the window.
        public let measurePoints: [Point]
        /// "+0:15 since Oct 3", or nil with one session or no change.
        public let measureChange: String?

        public init(_ history: ExerciseHistory, since start: Date) {
            let steps = history.steps(since: start)
            self.steps = steps
            work = history.work(since: start)
            sharedDayIDs = history.sharedDayIDs
            bestLb = history.bestE1RMLb
            gaps = ExerciseHistory.gaps(steps.map(\.date))
            let ids = Set(steps.map(\.id))
            let pairs = history.sessions.filter { ids.contains($0.id) }
                .compactMap { session in session.bestSetText.map { (session.id, $0) } }
            bestSets = Dictionary(pairs, uniquingKeysWith: { first, _ in first })
            lowLb = steps.map(\.e1rmLb).min() ?? 0
            highLb = steps.map(\.bestLb).max() ?? 0
            let span = (steps.last?.date ?? .now).timeIntervalSince(steps.first?.date ?? .now)
            isLong = span > 60 * 86_400
            let points = history.best == nil ? [] : history.points(.measure, since: start)
            measurePoints = points
            measureChange = Self.change(points, best: history.best, scale: history.scale)
        }

        /// "+0:15 since Oct 3": last minus first, in the type's own words.
        static func change(_ points: [Point], best: MeasureBest?, scale: DistanceUnit) -> String? {
            guard let best, points.count > 1, let first = points.first, let last = points.last,
                let change = best.changeText(last.value - first.value, scale: scale)
            else { return nil }
            return "\(change) since \(first.date.formatted(.dateTime.day().month(.abbreviated)))"
        }

        /// Before anything has loaded.
        public static let empty = Figures(ExerciseHistory(sessions: []), since: .distantPast)
    }

    /// Builds the figures on a background thread.
    @concurrent
    public static func figures(_ history: ExerciseHistory, since start: Date) async -> Figures {
        Figures(history, since: start)
    }
}
