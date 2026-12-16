import Foundation
import SwiftData
import Training

/// A lighter day, offered and never forced: the first working set of a
/// lift Topset knows felt 2 or more RPE heavier than its e1RM predicts.
public struct LighterDay {
    /// "First set felt heavier than usual. A lighter day: 175."
    public let because: String
    /// The lighter load, in pounds.
    public let loadLb: Double
    let from: Double
    public let exercise: WorkoutExercise

    /// Still worth offering: one working set logged, and sets still waiting at
    /// the planned load. Logging the next set, or typing a weight, ends it.
    public var isOpen: Bool {
        let sets = exercise.orderedSets.filter { $0.type != .warmup }
        return sets.count(where: \.isLogged) == 1 && sets.contains { !$0.isLogged && $0.loadLb == from }
    }
}

extension WorkoutLog {
    /// The offer after a rated first working set, or nil when it felt as
    /// expected, the lift is still finding its weight (its sets already move
    /// the load), or no working set is left at the load it lifted. Warm-ups
    /// are never rated, so they never offer. The rating is read through the
    /// lifter's rating offset.
    public func lighterDay(after set: WorkoutSet) -> LighterDay? {
        guard set.type == .working, set.isLogged, let rpe = set.rpe, let planned = set.loadLb,
            let reps = set.reps, let exercise = set.exercise, let catalog = Catalog.exercise(exercise.exerciseID)
        else { return nil }
        let sets = exercise.orderedSets
        let earlier = sets.prefix { $0.id != set.id }
        guard !earlier.contains(where: { $0.type != .warmup && $0.isLogged }),
            sets.contains(where: { $0.type != .warmup && !$0.isLogged && $0.loadLb == planned }),
            let workout = exercise.workout, case let offset = ratingOffset(before: workout.startedAt),
            let calibration = calibration(of: exercise, offset: offset), calibration.state != .finding
        else { return nil }
        let gym = Profile(context: context).current()?.defaultGym?.input ?? WeightUnit.current.standardGym
        guard
            let offer = SessionStart.offDayOffer(
                plannedLb: planned, e1rmLb: calibration.e1rmLb,
                firstSet: InSession.Rated(
                    loadLb: planned, reps: reps, rpe: RatingOffset.corrected(rpe, applied: offset.applied)),
                kit: InSession.Kit(catalog.loadingType, gym, assisted: catalog.tracking == .assistedReps)),
            let because = offer.because
        else { return nil }
        return LighterDay(because: because, loadLb: offer.loadLb, from: planned, exercise: exercise)
    }

    /// Takes the lighter day: the working sets still at the planned load
    /// move to the lighter one. Undo puts them back.
    @discardableResult
    public func take(_ day: LighterDay) -> LoadChange? {
        let moving = day.exercise.orderedSets.filter { $0.type != .warmup && !$0.isLogged && $0.loadLb == day.from }
        guard !moving.isEmpty, let workout = day.exercise.workout else { return nil }
        let change = LoadChange(because: day.because, loadLb: day.loadLb, previous: moving.map { ($0, day.from) })
        for set in moving { set.loadLb = day.loadLb }
        commit(workout)
        Diagnostics.note("lighter day taken", area: "workout", ["sets": .int(moving.count)])
        return change
    }
}
