import Foundation
import Training

/// One lift's line on History's Lifts list: its estimated 1RM (or a hold's,
/// carry's or cardio's own best) at each session in a window, oldest first,
/// for the sparkline and the change over the window.
public struct LiftTrend: Hashable, Sendable {
    public let exerciseID: String
    /// Est. max in pounds, or seconds, pounds or metres for `best`.
    public let values: [Double]
    /// What `values` measure when it isn't an estimated 1RM.
    public let best: MeasureBest?
    /// `values` are each session's heaviest working weight: a lift whose
    /// sets give no estimate in the window, such as sets of 15.
    public var topSet = false
    public let scale: DistanceUnit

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
            let metric: ExerciseHistory.Metric = history.best == nil ? .e1rm : .measure
            let values = history.points(metric, since: .distantPast).map(\.value)
            // Sets too long for an estimate still climb in weight: draw that.
            let tops = history.points(.topSet, since: .distantPast).map(\.value)
            if metric == .e1rm, values.count < 2, tops.count >= 2, traits.tracking == .weightReps {
                var trend = LiftTrend(exerciseID: id, values: tops, best: nil, scale: history.scale)
                trend.topSet = true
                trends[id] = trend
                continue
            }
            trends[id] = LiftTrend(exerciseID: id, values: values, best: history.best, scale: history.scale)
        }
        return trends
    }
}
