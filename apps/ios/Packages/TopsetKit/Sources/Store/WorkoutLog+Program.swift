import Contracts
import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// Starts a program day: each exercise with the day's sets, reps and
    /// target effort, pre-filled with the progression rule's next load when
    /// there is one, else the program's starting load. This week's changes to
    /// the day ("This week only", an accepted session adjustment) apply first.
    /// Returns the workout already running instead, if there is one.
    public func start(_ day: ProgramDay, for athlete: Athlete?, at date: Date = .now) -> Workout {
        if let running = activeWorkout() { return running }
        let workout = Workout(name: day.name, startedAt: date)
        context.insert(workout)
        let book = ProgramBook(context: context)
        let program = book.activeProgram()
        // A planned day done before the program's first day starts the program
        // that day, so it counts as week 1 everywhere: Home, Programs and the server.
        if let program, program.calendar?.hasStarted(now: date) == false {
            book.start(program, on: date, at: date)
        }
        workout.programID = program?.id
        workout.dayKey = program == nil ? nil : day.dayKey
        let plan = program.map { book.thisWeek(day, in: $0, at: date) } ?? SessionPlan(day: day, changes: [])
        for (index, slot) in plan.slots.enumerated() {
            guard let exercise = Catalog.exercise(slot.prescription.exerciseID) else { continue }
            add(exercise, to: workout, slot: slot, position: index + 1)
        }
        tidySupersets(workout.orderedExercises)
        if athlete?.preferences?.suggestWarmups == true {
            for exercise in workout.orderedExercises { fillWarmUps(exercise) }
        }
        // A superset rests after the round, as long as its last lift's rest.
        for block in workout.blocks where block.count > 1 {
            let rest = block.last?.supersetRestSeconds
            for lift in block { lift.supersetRestSeconds = rest }
        }
        commit(workout, at: date)
        Diagnostics.note(
            "workout started", area: "workout", ["plan": .name("program"), "exercises": .int(plan.slots.count)])
        return workout
    }

    private func add(_ exercise: CatalogExercise, to workout: Workout, slot: SessionPlan.Slot, position: Int) {
        let prescription = slot.prescription
        let gym = Profile(context: context).current()?.defaultGym?.input ?? WeightUnit.current.standardGym
        let stats = ExerciseStatsQuery.stats(for: exercise.id, in: context)
        let planned = slot.load(from: stats?.nextLoadLb ?? prescription.target.loadLb)
        var load = slot.loadPct == 0 ? planned : planned.map { Loads.snap($0, loadingType: exercise.loadingType) }
        var reason = slot.loadLb == nil && slot.loadPct == 0 && stats?.nextLoadLb != nil ? stats?.because : nil
        // Weeks away: the first load back is lighter, and says why.
        if let base = load, let last = stats?.lastPerformedAt {
            let back = SessionStart.afterLayoff(
                base, dates: (LocalDate.string(for: last), LocalDate.string(for: workout.startedAt)),
                kit: InSession.Kit(exercise.loadingType, gym, assisted: exercise.tracking == .assistedReps))
            if back.because != nil {
                load = back.loadLb
                reason = back.because
            }
        }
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
        entry.workout = workout
        entry.note = prescription.note
        entry.targetReason = reason?.isEmpty == false ? reason : nil
        entry.slotKey = prescription.slotKey
        entry.superset = prescription.superset
        entry.supersetRestSeconds = prescription.superset == nil ? nil : prescription.restSeconds
        context.insert(entry)
        let rows =
            measure.map { Prefill.measuredSets(sets: plan.sets, loadLb: load, measure: $0) }
            ?? Prefill.workingSets(sets: plan.sets, reps: reps, loadLb: load, last: stats?.lastSets ?? [])
        for (index, row) in rows.enumerated() {
            insertSet(WorkoutSet(position: index + 1, row: row), into: entry)
        }
    }
}
