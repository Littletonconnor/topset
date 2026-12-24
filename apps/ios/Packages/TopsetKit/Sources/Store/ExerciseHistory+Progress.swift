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

    /// Oldest first, from a date on: sessions with at least one loaded working set.
    public func work(since start: Date) -> [Work] {
        sessions.reversed().filter { $0.date >= start }.compactMap { session in
            let working = session.sets.filter { $0.type.isWork && ($0.reps ?? 0) > 0 }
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
        /// The heaviest set or most reps of each session, for a lift without an estimate.
        public let climb: Climb?
        /// Breaks of three weeks or more inside the window.
        public let gaps: [Gap]
        /// Each step's best set, and the set behind each step's line, as
        /// "250 × 4 @ 9", by session id.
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
            let climb = history.climb(since: start)
            self.climb = climb
            gaps = ExerciseHistory.gaps(climb?.points.map(\.date) ?? steps.map(\.date))
            let ids = Set(steps.map(\.id) + steps.map(\.trendID))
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
