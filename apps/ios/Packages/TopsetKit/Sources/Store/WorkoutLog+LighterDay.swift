import Foundation
import SwiftData
import Training

/// A lighter day, offered and never forced: the last warm-up of a lift
/// Topset knows felt 2 or more RPE heavier than its e1RM predicts.
public struct LighterDay {
    /// "Warm-up felt heavier than usual. A lighter day: 175."
    public let because: String
    let loadLb: Double
    let from: Double
    let exercise: WorkoutExercise
}

extension WorkoutLog {
    /// The offer after a rated last warm-up, or nil when it felt as expected,
    /// the lift is still finding its weight (its warm-up already sets the
    /// load), or no working set is left at the planned load.
    public func lighterDay(after set: WorkoutSet, warmupRpe: Double? = nil) -> LighterDay? {
        guard set.type == .warmup, set.isLogged, let rpe = warmupRpe ?? set.rpe, let load = set.loadLb,
            let reps = set.reps, let exercise = set.exercise, let catalog = Catalog.exercise(exercise.exerciseID)
        else { return nil }
        let later = exercise.orderedSets.drop { $0.id != set.id }.dropFirst()
        guard !later.contains(where: { $0.type == .warmup }),
            let planned = later.first(where: { $0.type != .warmup && !$0.isLogged })?.loadLb,
            let calibration = calibration(of: exercise), calibration.state != .finding
        else { return nil }
        let gym = Profile(context: context).current()?.defaultGym?.input ?? WeightUnit.current.standardGym
        guard
            let offer = SessionStart.offDayOffer(
                plannedLb: planned, e1rmLb: calibration.e1rmLb,
                warmup: InSession.Rated(loadLb: load, reps: reps, rpe: rpe), kit: (catalog.loadingType, gym)),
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
        let change = LoadChange(because: day.because, previous: moving.map { ($0, day.from) })
        for set in moving { set.loadLb = day.loadLb }
        commit(workout)
        Diagnostics.note("lighter day taken", area: "workout", ["sets": .int(moving.count)])
        return change
    }
}
