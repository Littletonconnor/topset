import Contracts
import Foundation
import SwiftData
import Training

/// One lift of a program day, as the day plans it.
extension WorkoutLog {
    @discardableResult
    func add(_ exercise: CatalogExercise, to workout: Workout, slot: SessionPlan.Slot, position: Int)
        -> WorkoutExercise
    {
        let planned = planned(exercise, slot: slot, on: workout.startedAt, position: position)
        planned.lift.workout = workout
        context.insert(planned.lift)
        for set in planned.sets { insertSet(set, into: planned.lift) }
        return planned.lift
    }

    /// The lift and its working sets as the day opens them, in no workout yet.
    func planned(_ exercise: CatalogExercise, slot: SessionPlan.Slot, on date: Date, position: Int = 1)
        -> (lift: WorkoutExercise, sets: [WorkoutSet])
    {
        let prescription = slot.prescription
        let gym = gymInput.forLift(exercise)
        let stats = self.stats(of: exercise.id)
        let opening = OpeningLoad(
            slot, exercise: exercise, stats: stats, gym: gym, on: date, log: self)
        let load = opening.loadLb
        // A hold, carry or piece of cardio aims for the progression's next
        // time or distance, else the program's own, else a starting plan.
        let programmed = MeasureRange(plan: prescription.target)
        let measure =
            exercise.tracking.isMeasured
            ? stats?.nextMeasure ?? programmed
                ?? MeasureRange.starting(tracking: exercise.tracking, scale: exercise.scale)
            : nil
        let reps = measure == nil ? prescription.reps.map { Bounds(min: $0.min, max: $0.max) } : nil
        let plan = PrescriptionInput(
            sets: prescription.sets,
            reps: reps,
            rpe: prescription.rpe.map { Bounds(min: $0.min, max: $0.max) },
            target: load.map { .load(lb: $0) } ?? .rpe
        )
        let entry = WorkoutExercise(
            exercise: exercise,
            position: position,
            plan: plan,
            targetLoadLb: load,
            lastTime: stats.flatMap { exercise.lastTimeText($0.lastSets) }
        )
        entry.measure = measure
        entry.note = prescription.note
        entry.targetReason = opening.because?.isEmpty == false ? opening.because : nil
        entry.slotKey = prescription.slotKey
        entry.percent = opening.percent?.pct
        entry.maxLb = opening.percent?.maxLb
        entry.amrapLast = prescription.amrapLast && !opening.findsMax
        if opening.findsMax { (entry.repsMin, entry.repsMax) = (5, 5) }
        entry.superset = prescription.superset
        entry.restSeconds = prescription.superset == nil ? prescription.restSeconds : nil
        entry.supersetRestSeconds = prescription.superset == nil ? nil : prescription.restSeconds
        var rows =
            measure.map { Prefill.measuredSets(sets: plan.sets, loadLb: load, measure: $0) }
            ?? opening.rows(plan, stats: stats)
        // A top set and back-offs: the sets after the first go lighter by the program's percent.
        entry.takeStyle(SchemeSettings(prescription))
        if let lighter = slot.lighter, let percent = opening.percent {
            let load = ProgramSpec.load(pct: lighter.pct, maxLb: percent.maxLb, exercise: exercise, gym: gym)
            rows = Self.afterHeavyRep(rows, reps: lighter.reps, loadLb: load)
        }
        if prescription.scheme == .topBackoff, let pct = prescription.backoffPct {
            rows = Prefill.backOffs(rows, pct: pct) { Loads.snap($0, loadingType: exercise.loadingType, gym: gym) }
        }
        let sets = rows.enumerated().map { index, row in
            let set = WorkoutSet(position: index + 1, row: row)
            if opening.sets.indices.contains(index) { set.ownReps = opening.sets[index].reps }
            return set
        }
        return (entry, sets)
    }
}
