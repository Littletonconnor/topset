import Contracts
import Foundation
import SwiftData
import Training

/// A ramping program: each week's sets and RPE come from the written week 1
/// and what was logged so far in the run of weeks (Training's `BlockRamp`),
/// the same arithmetic the server shows an AI in get_program.
extension ProgramBook {
    /// The day as a ramping program runs it in `week`; the day unchanged when the program doesn't ramp.
    public func ramped(_ day: ProgramDay, in program: Program, week: Int) -> ProgramDay {
        guard let plan = program.current?.plan, plan.ramp else { return day }
        let slots = plan.days.flatMap(\.prescriptions)
        let exercises = Dictionary(
            slots.compactMap { slot in
                Catalog.exercise(slot.exerciseID).map { (slot.exerciseID, Self.rampExercise($0)) }
            }
        ) { first, _ in first }
        let logged = loggedByWeek(program)
        let input = BlockRamp.PlanInput(
            prescriptions: slots.map(Self.rampPrescription),
            at: BlockRamp.Week(week: week, weeks: plan.weeks, deloads: plan.deload?.weeks ?? []),
            exercise: { exercises[$0] },
            logged: { week, slotKey in logged["\(week):\(slotKey)"] })
        let weekPlan = BlockRamp.plan(input)
        var day = day
        day.prescriptions = day.prescriptions.map { written in
            guard let found = weekPlan[written.slotKey] else { return written }
            var slot = written
            slot.sets = found.sets
            slot.rpe = found.rpe.map { WireRange(min: $0.min, max: $0.max) }
            return slot
        }
        return day
    }

    /// Logged sets of the program's finished workouts, by "week:slot".
    private func loggedByWeek(_ program: Program) -> [String: [SetInput]] {
        guard let calendar = program.calendar else { return [:] }
        let workouts = (try? context.fetch(WorkoutQuery.completed(programID: program.id))) ?? []
        var logged: [String: [SetInput]] = [:]
        for workout in workouts {
            let week = calendar.week(of: workout.startedAt)
            for exercise in workout.orderedExercises {
                guard let slotKey = exercise.slotKey else { continue }
                logged["\(week):\(slotKey)", default: []] += exercise.orderedSets.filter(\.isLogged).map(\.input)
            }
        }
        return logged
    }

    private static func rampPrescription(_ slot: Prescription) -> BlockRamp.Prescription {
        BlockRamp.Prescription(
            slotKey: slot.slotKey, exerciseId: slot.exerciseID, sets: slot.sets,
            reps: slot.reps.map { Bounds(min: $0.min, max: $0.max) },
            rpe: slot.rpe.map { Bounds(min: $0.min, max: $0.max) })
    }

    private static func rampExercise(_ exercise: CatalogExercise) -> BlockRamp.Exercise {
        BlockRamp.Exercise(
            mechanic: exercise.mechanic, loadingType: exercise.loadingType, primaryMuscles: exercise.primaryMuscles,
            secondaryMuscles: exercise.secondaryMuscles)
    }
}
