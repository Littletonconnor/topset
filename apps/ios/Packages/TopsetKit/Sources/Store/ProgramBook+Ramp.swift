import Contracts
import Foundation
import SwiftData
import Training

/// A ramping program: each week's sets and RPE come from the written week 1
/// and what was logged so far in the run of weeks (Training's `BlockRamp`),
/// the same arithmetic the server shows an AI in get_program.
extension ProgramBook {
    /// The day as the program runs it in `week`: a lift whose weeks are written out at that week's numbers, any
    /// other as the ramp works it out, or unchanged when the program doesn't ramp.
    public func ramped(_ day: ProgramDay, in program: Program, week: Int) -> ProgramDay {
        var day = day
        for index in day.prescriptions.indices { day.prescriptions[index] = day.prescriptions[index].inWeek(week) }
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
        let calendar = ProgramCalendar(startedOn: program.startedOn, weeks: plan.weeks, resumes: program.resumes)
        let weekPlan = BlockRamp.plan(input, met: metInRun(program, calendar: calendar, at: at))
        day.prescriptions = day.prescriptions.map { written in
            guard written.byWeek.isEmpty, let found = weekPlan[written.slotKey] else { return written }
            var slot = written
            slot.sets = found.sets
            slot.rpe = found.rpe.map { WireRange(min: $0.min, max: $0.max) }
            if let percent = found.percent {
                slot.bySet = Self.shifted(written, to: percent)
                slot.reps = percent.reps.map { WireRange(min: $0.min, max: $0.max) }
                slot.amrapLast = percent.amrapLast
                slot.target = .percentOfE1RM(percent.pct, maxLb: written.target.percent?.maxLb)
            }
            return slot
        }
        return day
    }

    /// A lift's own sets in the week, each moved as far as its heaviest one.
    private static func shifted(_ written: Prescription, to week: PercentSlot) -> [SetDose] {
        let points = week.pct - (written.target.percent?.pct ?? week.pct)
        let moreReps = (week.reps?.min ?? 0) - (written.reps?.min ?? 0)
        return BySet.shifted(written.bySet.map(\.dose), points: points, moreReps: moreReps).map(SetDose.init)
    }

    /// The slots met in each earlier week of `at`'s run, oldest first: a
    /// slot counts when every workout that trained it that week met it. Reads
    /// only the run's finished workouts and the slots each marked as it
    /// finished, never their sets, so a day opens inside a tap.
    private func metInRun(_ program: Program, calendar: ProgramCalendar?, at: BlockRamp.Week) -> [[String]] {
        guard let calendar, let run = BlockRamp.run(of: at), run.index > 0 else { return [] }
        let first = at.week - run.index
        // Where each week of the run starts, and where the last one ends: a workout's week is the bounds it falls
        // between, found once here rather than by calendar arithmetic for every workout.
        let bounds = (0...run.index).map { calendar.firstDate(week: first + $0) }
        guard bounds.count == run.index + 1, let from = bounds.first, let until = bounds.last else { return [] }
        let status = Workout.Status.completed.rawValue
        let id: String? = program.id
        // Whole workouts: on CI's simulator, naming `propertiesToFetch` made this fetch twice as slow, not faster.
        let descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate {
                $0.statusRaw == status && $0.programID == id && $0.startedAt >= from && $0.startedAt < until
            })
        var met = Array(repeating: Set<String>(), count: run.index)
        var missed = Array(repeating: Set<String>(), count: run.index)
        for workout in Diagnostics.attempt({ try context.fetch(descriptor) }) ?? [] {
            // `bounds` keeps its indices in the slice: the end bound at index i closes week i - 1 of the run.
            guard let end = bounds.dropFirst().firstIndex(where: { workout.startedAt < $0 }) else { continue }
            let judged = Self.judged(workout)
            met[end - 1].formUnion(judged.met)
            missed[end - 1].formUnion(judged.missed)
        }
        return zip(met, missed).map { $0.subtracting($1).sorted() }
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
            rpe: slot.rpe.map { Bounds(min: $0.min, max: $0.max) }, pct: slot.target.percent?.pct,
            amrapLast: slot.amrapLast)
    }

    private static func rampExercise(_ exercise: CatalogExercise) -> BlockRamp.Exercise {
        BlockRamp.Exercise(
            mechanic: exercise.mechanic, loadingType: exercise.loadingType, primaryMuscles: exercise.primaryMuscles,
            secondaryMuscles: exercise.secondaryMuscles)
    }
}
