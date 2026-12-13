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
        let at = BlockRamp.Week(week: week, weeks: plan.weeks, deloads: plan.deload?.weeks ?? [])
        let logged = loggedInRun(program, at: at)
        let input = BlockRamp.PlanInput(
            prescriptions: slots.map(Self.rampPrescription),
            at: at,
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

    /// Logged sets of the program's finished workouts by "week:slot", only
    /// from the earlier weeks of `at`'s run: at most a block's worth, however
    /// long the program's history.
    private func loggedInRun(_ program: Program, at: BlockRamp.Week) -> [String: [SetInput]] {
        guard let calendar = program.calendar, let run = BlockRamp.run(of: at), run.index > 0,
            let from = calendar.calendar.date(byAdding: .day, value: (at.week - run.index - 1) * 7, to: calendar.start),
            let until = calendar.calendar.date(byAdding: .day, value: (at.week - 1) * 7, to: calendar.start)
        else { return [:] }
        let status = Workout.Status.completed.rawValue
        let id: String? = program.id
        let descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate {
                $0.statusRaw == status && $0.programID == id && $0.startedAt >= from && $0.startedAt < until
            })
        let workouts = (try? context.fetch(descriptor)) ?? []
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
