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
        let input = BlockRamp.PlanInput(
            prescriptions: slots.map(Self.rampPrescription), at: at, exercise: { exercises[$0] },
            logged: { _, _ in nil })
        // The calendar comes from the plan already decoded here: `program.calendar` decodes it again.
        let calendar = ProgramCalendar(startedOn: program.startedOn, weeks: plan.weeks)
        let weekPlan = BlockRamp.plan(input, met: metInRun(program, calendar: calendar, at: at))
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

    /// The slots met in each earlier week of `at`'s run, oldest first: a
    /// slot counts when every workout that trained it that week met it. Reads
    /// only the run's finished workouts and the slots each marked as it
    /// finished, never their sets, so a day opens inside a tap.
    private func metInRun(_ program: Program, calendar: ProgramCalendar?, at: BlockRamp.Week) -> [[String]] {
        guard let calendar, let run = BlockRamp.run(of: at), run.index > 0,
            let from = calendar.calendar.date(byAdding: .day, value: (at.week - run.index - 1) * 7, to: calendar.start),
            let until = calendar.calendar.date(byAdding: .day, value: (at.week - 1) * 7, to: calendar.start)
        else { return [] }
        let status = Workout.Status.completed.rawValue
        let id: String? = program.id
        var descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate {
                $0.statusRaw == status && $0.programID == id && $0.startedAt >= from && $0.startedAt < until
            })
        // Only what the loop below reads; a workout kept before slots were judged faults in the rest.
        descriptor.propertiesToFetch = [\.startedAt, \.slotsMet, \.slotsMissed]
        var met: [Int: Set<String>] = [:]
        var missed: [Int: Set<String>] = [:]
        for workout in (try? context.fetch(descriptor)) ?? [] {
            let week = calendar.week(of: workout.startedAt)
            let judged = Self.judged(workout)
            met[week, default: []].formUnion(judged.met)
            missed[week, default: []].formUnion(judged.missed)
        }
        return (at.week - run.index..<at.week).map { week in
            met[week, default: []].subtracting(missed[week, default: []]).sorted()
        }
    }

    /// A workout's met and missed slots; one finished before they were kept is judged from its sets.
    private static func judged(_ workout: Workout) -> (met: [String], missed: [String]) {
        if let met = workout.slotsMet, let missed = workout.slotsMissed { return (met, missed) }
        let slotted = workout.orderedExercises.filter { $0.slotKey != nil }
        let met = slotted.filter(WorkoutLog.met)
        return (met.compactMap(\.slotKey), slotted.filter { !WorkoutLog.met($0) }.compactMap(\.slotKey))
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
