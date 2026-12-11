import Contracts
import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// Starts a program day: each exercise with the day's sets, reps and
    /// target effort, pre-filled with the progression rule's next load when
    /// there is one, else the program's starting load. Returns the workout
    /// already running instead, if there is one.
    public func start(_ day: ProgramDay, for athlete: Athlete?, at date: Date = .now) -> Workout {
        if let running = activeWorkout() { return running }
        let workout = Workout(name: day.name, startedAt: date)
        context.insert(workout)
        for (index, prescription) in day.prescriptions.enumerated() {
            guard let exercise = Catalog.exercise(prescription.exerciseID) else { continue }
            add(exercise, to: workout, prescription: prescription, position: index + 1)
        }
        commit(workout, at: date)
        return workout
    }

    private func add(_ exercise: CatalogExercise, to workout: Workout, prescription: Prescription, position: Int) {
        let stats = ExerciseStatsQuery.stats(for: exercise.id, in: context)
        let load = stats?.nextLoadLb ?? prescription.target.loadLb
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
        context.insert(entry)
        let rows = Prefill.workingSets(sets: plan.sets, reps: reps, loadLb: load, last: stats?.lastSets ?? [])
        for (index, row) in rows.enumerated() {
            insertSet(WorkoutSet(position: index + 1, row: row), into: entry)
        }
    }
}
