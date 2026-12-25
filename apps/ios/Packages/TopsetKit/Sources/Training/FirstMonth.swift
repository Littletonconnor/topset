/// A new lifter's first month, set beside where it began: what each lift was on
/// the first day it had found its weight, and what it is now. Built from
/// the log alone, for a page that opens once 28 days and 8 workouts are behind them.
public struct FirstMonth: Hashable, Sendable {
    /// Days the page covers at least.
    public static let days = 28
    /// Workouts it waits for: two weeks of training has little to compare.
    public static let fewestWorkouts = 8
    /// Days Today offers it.
    static let offeredDays = 7
    /// "Now" is the best of a lift's last workouts, so one off day doesn't hide a month.
    static let latestWorkouts = 3

    /// The days the page covers, both ends included, and the day it first shows.
    public struct Span: Hashable, Sendable {
        public let from: String
        public let through: String
        public let opensOn: String

        /// Nil before the eighth workout.
        /// - Parameter workoutDays: "2026-11-30" for every lifting workout, oldest first.
        public init?(_ workoutDays: [String]) {
            guard workoutDays.count >= FirstMonth.fewestWorkouts, let first = workoutDays.first else { return nil }
            let month = LocalDay.adding(FirstMonth.days - 1, to: first)
            let eighth = workoutDays[FirstMonth.fewestWorkouts - 1]
            from = first
            through = max(month, eighth)
            // The eighth workout opens the page on its own day; a full month opens it the morning after.
            opensOn = eighth > month ? eighth : LocalDay.adding(1, to: month)
        }

        public func hasOpened(on today: String) -> Bool { today >= opensOn }

        /// Whether Today offers it: for a week from the day it opens.
        public func isOffered(on today: String) -> Bool {
            hasOpened(on: today) && today < LocalDay.adding(FirstMonth.offeredDays, to: opensOn)
        }
    }

    /// One set to compare: its weight, or the help taken off on an assisted lift, and its reps.
    public struct Mark: Hashable, Sendable {
        public let loadLb: Double
        public let reps: Int

        public init(loadLb: Double, reps: Int) {
            self.loadLb = loadLb
            self.reps = reps
        }

        /// How much the set asked for, at the usual rep estimate; reps alone without a weight.
        fileprivate var demand: Double { loadLb > 0 ? loadLb * (1 + Double(reps) / 30) : Double(reps) }
    }

    public enum Change: Hashable, Sendable {
        /// Pounds more on the bar, or less help.
        case weight(Double)
        /// More reps at the same weight.
        case reps(Int)
        case same
        case down
    }

    public struct Lift: Hashable, Sendable, Identifiable {
        public let id: String
        public let from: Mark
        /// The day `from` was lifted.
        public let since: String
        public let now: Mark
        public let change: Change
        /// Less weight is more: help taken off.
        public let isAssisted: Bool
        /// A press, pull, squat or hinge.
        let isMain: Bool

        /// Up at the same reps or more, so nothing about the gain needs explaining.
        fileprivate var isPlain: Bool { now.reps >= from.reps }

        /// How far the lift came for its size: 20 lb on a chest press beats 30 lb on a leg press.
        fileprivate var share: Double {
            switch change {
            case .weight(let pounds): from.loadLb > 0 ? pounds / from.loadLb : 1
            case .reps(let reps): Double(reps) / Double(max(from.reps, 1))
            case .same, .down: 0
            }
        }

        /// Weight first, then reps, then the lifts that held, then any that slipped.
        fileprivate var order: Int {
            switch change {
            case .weight: 0
            case .reps: 1
            case .same: 2
            case .down: 3
            }
        }

        public var isUp: Bool { order < 2 }
    }

    /// One lift's logged sets on one day.
    public struct Day: Hashable, Sendable {
        public let localDate: String
        public let sets: [SetInput]

        public init(localDate: String, sets: [SetInput]) {
            self.localDate = localDate
            self.sets = sets
        }
    }

    public let span: Span
    /// Workouts in the span.
    public let workouts: Int
    /// Workouts in each of its weeks, counted from the first day.
    public let weeks: [Int]
    /// The one lift the page leads with; nil when nothing went up.
    public let best: Lift?
    /// Every other lift, the most moved first.
    public let others: [Lift]

    /// - Parameters:
    ///   - workoutDays: "2026-11-30" for every lifting workout, oldest first.
    ///   - lifts: from `lift(_:days:lifter:)`.
    public init(span: Span, workoutDays: [String], lifts: [Lift]) {
        self.span = span
        let inside = workoutDays.filter { $0 >= span.from && $0 <= span.through }
        workouts = inside.count
        var weeks = Array(repeating: 0, count: LocalDay.daysBetween(span.from, span.through) / 7 + 1)
        for day in inside { weeks[LocalDay.daysBetween(span.from, day) / 7] += 1 }
        self.weeks = weeks
        let ordered = lifts.sorted {
            if $0.order != $1.order { return $0.order < $1.order }
            return $0.share == $1.share ? $0.id < $1.id : $0.share > $1.share
        }
        let best = Self.leading(ordered)
        self.best = best
        others = ordered.filter { $0.id != best?.id }
    }

    /// A press, pull, squat or hinge that went up at the same reps or more, then any lift that did, then any gain.
    private static func leading(_ ordered: [Lift]) -> Lift? {
        let up = ordered.filter(\.isUp)
        return up.first { $0.isMain && $0.isPlain && !$0.isAssisted } ?? up.first { $0.isPlain && !$0.isAssisted }
            ?? up.first
    }

    private static let mainPatterns: Set<String> = [
        "horizontal_push", "incline_push", "vertical_push", "dip", "horizontal_pull", "vertical_pull", "squat", "hinge",
    ]

    /// One lift, day 1 beside now. Nil for a hold, a carry or cardio, and for
    /// a lift done on fewer than two days since it found its weight.
    /// - Parameters:
    ///   - days: its days in the span, oldest first.
    ///   - hasFound: whether the lift had found its weight once that day was done.
    public static func lift(_ exercise: CalibrationExercise, days: [Day], hasFound: (Int) -> Bool) -> Lift? {
        guard [.weightReps, .reps, .assistedReps].contains(exercise.tracking) else { return nil }
        let isAssisted = exercise.tracking == .assistedReps
        let marks = days.map { day in marks(day.sets, exercise) }
        // Reps alone have no weight to find.
        let isWeighed = marks.contains { $0.contains { $0.loadLb > 0 } }
        guard
            let first = days.indices.first(where: { !marks[$0].isEmpty && (!isWeighed || isAssisted || hasFound($0)) }),
            let from = top(marks[first], isAssisted: isAssisted)
        else { return nil }
        let latest = days.indices.filter { $0 > first && !marks[$0].isEmpty }.suffix(latestWorkouts)
            .flatMap { marks[$0] }
        guard !latest.isEmpty else { return nil }
        let (now, change) = compare(from, with: latest, isAssisted: isAssisted)
        return Lift(
            id: exercise.id, from: from, since: days[first].localDate, now: now, change: change,
            isAssisted: isAssisted, isMain: mainPatterns.contains(exercise.movementPattern))
    }

    /// The working sets that can be compared.
    private static func marks(_ sets: [SetInput], _ exercise: CalibrationExercise) -> [Mark] {
        sets.compactMap { set in
            guard set.type.isWork, let reps = set.reps, reps > 0 else { return nil }
            let canBeUnloaded = exercise.tracking != .weightReps || exercise.loadingType == .bodyweight
            guard let load = set.loadLb ?? (canBeUnloaded ? 0 : nil) else { return nil }
            return Mark(loadLb: load, reps: reps)
        }
    }

    /// The day's hardest set: the least help, then the most reps, on an assisted lift.
    private static func top(_ marks: [Mark], isAssisted: Bool) -> Mark? {
        marks.max { lhs, rhs in
            if isAssisted, lhs.loadLb != rhs.loadLb { return lhs.loadLb > rhs.loadLb }
            return lhs.demand == rhs.demand ? lhs.loadLb < rhs.loadLb : lhs.demand < rhs.demand
        }
    }

    /// The set that says most plainly what changed: more weight for the same
    /// reps, then more reps at the same weight, then more weight for fewer reps
    /// when it still asked for more.
    private static func compare(_ from: Mark, with latest: [Mark], isAssisted: Bool) -> (Mark, Change) {
        let sign = isAssisted ? -1.0 : 1.0
        func gained(_ mark: Mark) -> Double { sign * (mark.loadLb - from.loadLb) }
        let ranked = latest.sorted {
            $0.loadLb == $1.loadLb ? $0.reps > $1.reps : sign * $0.loadLb > sign * $1.loadLb
        }
        if let heavier = ranked.first(where: { gained($0) > 0 && $0.reps >= from.reps }) {
            return (heavier, .weight(gained(heavier)))
        }
        if let longer = ranked.first(where: { gained($0) == 0 && $0.reps > from.reps }) {
            return (longer, .reps(longer.reps - from.reps))
        }
        if !isAssisted, from.loadLb > 0,
            let harder = ranked.first(where: { gained($0) > 0 && $0.demand > from.demand })
        {
            return (harder, .weight(gained(harder)))
        }
        if let level = ranked.first(where: { gained($0) == 0 && $0.reps == from.reps }) { return (level, .same) }
        return (top(latest, isAssisted: isAssisted) ?? from, .down)
    }
}

extension FirstMonth {
    /// Whether today could be in the week Today offers it, from days already at
    /// hand, so any other day reads nothing more.
    /// - Parameters:
    ///   - first: the first workout of any kind.
    ///   - liftingDays: the days lifted in the last months, in any order.
    public static func mayBeOffered(on today: String, first: String, liftingDays: [String]) -> Bool {
        guard LocalDay.daysBetween(first, today) >= days else { return false }
        guard let since = liftingDays.min(), LocalDay.daysBetween(since, today) >= days + offeredDays else {
            return true
        }
        let weekAgo = LocalDay.adding(-offeredDays, to: today)
        return liftingDays.count { $0 <= weekAgo } < fewestWorkouts
    }
}
