import Foundation
import Training

/// One lift over a window, for History's Lifts list: its estimated 1RM (or a hold's,
/// carry's or cardio's own best) at each session in a window, oldest first,
/// for the answer over the list.
public struct LiftTrend: Hashable, Sendable {
    public let exerciseID: String
    /// Est. max in pounds, best of three workouts, or seconds, pounds or metres for `best`.
    public let values: [Double]
    /// What `values` measure when it isn't an estimated 1RM.
    public let best: MeasureBest?
    /// `values` are each session's heaviest working weight or most reps: a lift
    /// whose sets give no estimate in the window, such as sets of 15 or pull-ups.
    public var climb: ExerciseHistory.Climb.Kind?
    public let scale: DistanceUnit
    /// When each of `values` was done.
    public var dates: [Date] = []
    /// Every workout in the window, for the weight the lift's own page leads with.
    public var history = ExerciseHistory(sessions: [])

    public var latest: Double? { values.last }

    /// Last minus first; nil with fewer than two sessions.
    public var change: Double? {
        guard values.count > 1, let first = values.first, let last = values.last else { return nil }
        return last - first
    }

    /// One workout's logged sets of one exercise.
    public struct Entry: Sendable {
        public let exerciseID: String
        public let workoutID: String
        public let date: Date
        public let sets: [SetInput]

        public init(exerciseID: String, workoutID: String, date: Date, sets: [SetInput]) {
            self.exerciseID = exerciseID
            self.workoutID = workoutID
            self.date = date
            self.sets = sets
        }
    }

    /// Each exercise's trend from finished workouts' sets.
    /// - Parameters:
    ///   - bodyweightLb: the lifter's, for assisted and weighted bodyweight lifts.
    ///   - exercise: an exercise's traits and distance scale; nil for an unknown id.
    public static func build(
        _ rows: [Entry], bodyweightLb: Double? = nil,
        exercise: (String) -> (traits: ExerciseTraits, scale: DistanceUnit)?
    ) -> [String: LiftTrend] {
        let byExercise = Dictionary(grouping: rows, by: \.exerciseID)
        var trends: [String: LiftTrend] = [:]
        for (id, entries) in byExercise {
            let known = exercise(id)
            let traits =
                known?.traits ?? ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
            let history = ExerciseHistory(
                entries.map { (id: $0.workoutID, date: $0.date, sets: $0.sets) }, traits: traits,
                scale: known?.scale ?? .short, bodyweightLb: bodyweightLb)
            // The best of three workouts, so one easy day never reads as lost strength.
            let line =
                history.best == nil
                ? history.steps(since: .distantPast).map { (date: $0.date, value: $0.trendLb) }
                : history.points(.measure, since: .distantPast).map { (date: $0.date, value: $0.value) }
            // No estimate to follow: the heaviest set or most reps still climb.
            if let climb = history.climb(since: .distantPast) {
                var trend = LiftTrend(
                    exerciseID: id, values: climb.points.map(\.value), best: nil, scale: history.scale)
                trend.climb = climb.kind
                trend.dates = climb.points.map(\.date)
                trend.history = history
                trends[id] = trend
                continue
            }
            var trend = LiftTrend(
                exerciseID: id, values: line.map(\.value), best: history.best, scale: history.scale)
            trend.dates = line.map(\.date)
            trend.history = history
            trends[id] = trend
        }
        return trends
    }
}
