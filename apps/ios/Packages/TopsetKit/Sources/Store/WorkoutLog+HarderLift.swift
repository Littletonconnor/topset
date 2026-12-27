import Contracts
import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// The heavier load a lift opens at because a harder version of it was
    /// just lifted for as much: push press from overhead press. Nil for a
    /// lift with no harder version, one that has been opened or done at that
    /// load before, and a lifter who sets the weights themselves or has their
    /// AI do it.
    func startFromHarder(
        _ exercise: CatalogExercise, over loadLb: Double?, target: (reps: Bounds?, rpeMax: Double?),
        at place: (gym: GymInput, date: Date)
    ) -> HarderLift.Start? {
        guard let ids = HarderLift.of[exercise.id], let reps = target.reps,
            (Profile(context: context).current()?.preferences?.progression ?? .double) == .double
        else { return nil }
        let done = ExerciseStatsQuery.stats(for: Set(ids), in: context)
        // In the pairs' order, so two that give the same load always name the same lift.
        let harder = ids.compactMap { done[$0] }.map { stats in
            HarderLift.Done(
                name: Catalog.name(stats.exerciseID), localDate: LocalDate.string(for: stats.lastPerformedAt),
                sets: stats.lastSets)
        }
        return HarderLift.start(
            over: loadLb, harder: harder,
            on: HarderLift.Day(
                target: RangeFit.Target(reps: reps, rpeMax: target.rpeMax ?? 9),
                today: LocalDate.string(for: place.date), kit: InSession.Kit(exercise.loadingType, place.gym))
        ) {
            // The weight it opened at counts too: a lifter who went lighter has had their say.
            ExerciseStatsQuery.exposures(of: exercise.id, before: place.date, in: context).map { entry in
                let lifted = entry.sets.filter { $0.isLogged && $0.type.isWork }.compactMap(\.loadLb).max() ?? 0
                return max(lifted, entry.targetLoadLb ?? 0)
            }
        }
    }
}

extension ProgramBook {
    /// How a lift opens next, in the program or, for a lifter without one,
    /// when a harder lift moves it up; nil when its own next time says it all.
    public func opens(_ exerciseID: String, at now: Date = .now) -> NextOpening? {
        if let planned = nextOpening(of: exerciseID, at: now) { return planned }
        guard HarderLift.of[exerciseID] != nil, let exercise = Catalog.exercise(exerciseID) else { return nil }
        let athlete = Profile(context: context).current()
        let stats = ExerciseStatsQuery.stats(for: exerciseID, in: context)
        let plan = StartingPlan.prescription(
            goal: athlete?.goal ?? .general, experience: athlete?.experience ?? .intermediate,
            mechanic: exercise.mechanic, loadLb: stats?.nextLoadLb)
        let reps = stats?.nextReps ?? plan.reps
        return WorkoutLog(context: context, defaults: defaults).startFromHarder(
            exercise, over: stats?.nextLoadLb, target: (reps, plan.rpe?.max),
            at: (athlete?.defaultGym?.input ?? WeightUnit.current.standardGym, now)
        ).map { NextOpening(loadLb: $0.loadLb, reps: reps, because: $0.because) }
    }
}
