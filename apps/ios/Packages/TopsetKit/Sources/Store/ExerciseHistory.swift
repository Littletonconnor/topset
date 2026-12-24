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
        /// The set the estimate came from.
        public let bestSet: SetInput?
        /// The set the estimate came from, "185 × 8 @ 8".
        public var bestSetText: String? { bestSet.map(PersonalBest.setText) }
        public let topSetLb: Double?
        /// A hold's, carry's or cardio's best working set: seconds, pounds
        /// or metres (`MeasureBest`). Nil for lifts in reps.
        public var measure: Double?

        /// "185 × 8, 8, 8 @ 8": working sets the house way.
        public var text: String {
            Prefill.lastTimeText(sets)
                ?? sets.filter { $0.type.isWork }.map(PersonalBest.setText).joined(
                    separator: ", ")
        }
    }

    /// What the chart plots.
    public enum Metric: String, CaseIterable, Hashable, Sendable {
        case e1rm
        case topSet
        /// The type's own best, for holds, carries and cardio.
        case measure
    }

    public struct Point: Hashable, Sendable, Identifiable {
        public let date: Date
        public let value: Double
        public var id: Date { date }
    }

    /// Newest first.
    public let sessions: [Session]
    /// What a hold, carry or piece of cardio charts; nil for lifts in reps.
    public var best: MeasureBest?
    /// Yards, miles or metres, as the exercise reads distance.
    public var scale: DistanceUnit = .short
    /// A lift logged with help taken off: more weight is easier, so its sets don't climb in load.
    public var isAssisted = false
    /// Cardio's fastest piece ever, "1:56 /500 m", worked out once on load.
    public var bestPace: String?

    public init(sessions: [Session]) {
        self.sessions = sessions.sorted { $0.date > $1.date }
    }

    /// Builds the figures for each workout's sets, read on `scale`.
    /// `bodyweightLb` gives assisted and weighted bodyweight lifts their estimate.
    public init(
        _ workouts: [(id: String, date: Date, sets: [SetInput])], traits: ExerciseTraits, scale: DistanceUnit = .short,
        bodyweightLb: Double? = nil
    ) {
        self.init(
            sessions: workouts.map { workout in
                let work = workout.sets.filter { $0.type.isWork }
                let best = E1RM.best(
                    work, tracking: traits.tracking, loadingType: traits.loadingType, bodyweightLb: bodyweightLb)
                let measure = MeasureBest(traits.tracking)?.value(of: work, tracking: traits.tracking)
                return Session(
                    id: workout.id,
                    date: workout.date,
                    sets: workout.sets,
                    e1rmLb: best?.e1rmLb,
                    bestSet: best.map { work[$0.setIndex] },
                    topSetLb: SetMath.topSet(work, traits, bodyweightLb: bodyweightLb)?.loadLb,
                    measure: measure
                )
            })
        best = MeasureBest(traits.tracking)
        self.scale = scale
        isAssisted = traits.tracking == .assistedReps
        if traits.tracking == .distanceTime {
            let pieces = sessions.compactMap { MeasureBest.fastest($0.sets, scale: scale) }
            bestPace = pieces.min { $0.seconds / $0.metres < $1.seconds / $1.metres }?.paceText()
        }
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
                case .measure: session.measure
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

    /// Records 1 to 10 reps: the heaviest working set for at least each
    /// count, and the load the latest estimate gives for it now.
    public func records() -> [RepRecords.Row<Date>] {
        let worked = sessions.map { session in
            (
                day: session.date,
                sets: session.sets.compactMap { set -> RepRecords.Set? in
                    guard set.type.isWork, let reps = set.reps, let load = set.loadLb else { return nil }
                    return RepRecords.Set(loadLb: load, reps: reps)
                }
            )
        }
        return RepRecords.rows(worked, e1rmLb: latest?.e1rmLb)
    }

    /// Sessions that share their day with another, whose rows show the time too.
    public var sharedDayIDs: Set<String> {
        let calendar = Calendar.current
        let byDay = Dictionary(grouping: sessions) { calendar.startOfDay(for: $0.date) }
        return Set(byDay.values.filter { $0.count > 1 }.flatMap { $0.map(\.id) })
    }

    /// The first point in the window, for "since Oct 3".
    public func firstPoint(_ metric: Metric, since start: Date) -> Point? {
        points(metric, since: start).first
    }
}
