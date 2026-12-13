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
        let stats = ExerciseStatsQuery.stats(for: exercise.id, in: context)
        let planned = slot.load(from: stats?.nextLoadLb ?? prescription.target.loadLb)
        let load = slot.loadPct == 0 ? planned : planned.map { Loads.snap($0, loadingType: exercise.loadingType) }
        let reps = prescription.reps.map { Bounds(min: $0.min, max: $0.max) }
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
            lastTime: stats.flatMap { Prefill.lastTimeText($0.lastSets) }
        )
        entry.workout = workout
        entry.note = prescription.note
        entry.slotKey = prescription.slotKey
        entry.superset = prescription.superset
        entry.supersetRestSeconds = prescription.superset == nil ? nil : prescription.restSeconds
        context.insert(entry)
        let rows = Prefill.workingSets(sets: plan.sets, reps: reps, loadLb: load, last: stats?.lastSets ?? [])
        for (index, row) in rows.enumerated() {
            insertSet(WorkoutSet(position: index + 1, row: row), into: entry)
        }
    }
}
