import Contracts
import Foundation
import SwiftData

/// Changes made from the live workout that reach the program: "from now on"
/// edits save the next version, and a change to today's session that arrives
/// while the workout runs (your AI's accepted adjustment, "This week only")
/// reaches its sets too.
extension ProgramBook {
    /// The running program's day this workout is, or nil when it was started
    /// without a program or that program has stopped.
    public func plan(of workout: Workout) -> WorkoutPlan? {
        guard let programID = workout.programID, let dayKey = workout.dayKey,
            let program = findProgram(programID), program.status == .active,
            let version = program.current, let calendar = program.calendar,
            let day = version.plan.days.first(where: { $0.dayKey == dayKey })
        else { return nil }
        let week = calendar.week(of: workout.startedAt)
        guard (1...calendar.weeks).contains(week) else { return nil }
        return WorkoutPlan(
            programID: programID, dayKey: dayKey, dayName: day.name, week: week, lastWeek: calendar.weeks,
            weekday: day.weekday, date: Calendar.current.startOfDay(for: workout.startedAt),
            slotKeys: day.prescriptions.map(\.slotKey))
    }

    /// One slot of the day as the current version plans it.
    public func prescription(_ slotKey: String, in plan: WorkoutPlan) -> Prescription? {
        findProgram(plan.programID)?.current?.plan.prescription(slotKey)
    }

    /// The weights of each of the day's lifts done at a percent of a max, by
    /// slot, over the weeks that max holds for.
    public func percentWeeks(in plan: WorkoutPlan) -> [String: [ProgramSpec.PercentWeek]] {
        guard let spec = findProgram(plan.programID)?.current?.plan,
            let day = spec.days.first(where: { $0.dayKey == plan.dayKey }),
            case let slots = day.prescriptions.filter({ $0.target.percent != nil }), !slots.isEmpty
        else { return [:] }
        let gym = Profile(context: context).gym
        return Dictionary(
            slots.map { slot in
                (slot.slotKey, spec.percentWeeks(of: slot, in: plan.week, gym: gym))
            }, uniquingKeysWith: { first, _ in first })
    }

    /// Saves edits to the day as the next version, from the workout's week to
    /// the end. Returns the change-log line that undoes it, or nil when the
    /// edits don't apply or change nothing.
    @discardableResult
    public func saveFromNowOn(_ changes: [ChangeOp], plan: WorkoutPlan, at date: Date = .now) -> ChangeEntry? {
        guard let program = findProgram(plan.programID), let current = program.current?.plan,
            let edited = Diagnostics.attempt({ try current.applying(changes) }), edited != current,
            let version = save(edited, to: program, fromWeek: plan.week, at: date)
        else { return nil }
        return entry(creating: version, of: program)
    }

    /// Another exercise in the slot from now on, keeping its sets and reps
    /// (`reps`, the slot's range now). The load starts from the new lift's
    /// history, else from effort; a hold, carry or piece of cardio starts
    /// from its time or distance instead of reps.
    public static func swap(
        _ slotKey: String, to exercise: CatalogExercise, reps: WireRange?, startingLb: Double?
    ) -> ChangeOp {
        let start = SlotStart(exercise, reps: reps, fallback: WireRange(min: 8, max: 12), loadLb: startingLb)
        var patch = PrescriptionPatch(reps: .some(start.reps), target: start.target)
        patch.bySet = []
        return .swapExercise(slotKey: slotKey, exerciseID: exercise.id, with: patch)
    }

    /// The slot's sets, reps, load, effort, rest and style as edited.
    public static func update(_ prescription: Prescription) -> ChangeOp {
        var patch = PrescriptionPatch(
            sets: prescription.sets, reps: .some(prescription.reps), target: prescription.target,
            rpe: .some(prescription.rpe), restSeconds: .some(prescription.restSeconds))
        patch.lastSet = prescription.amrapLast ? .asManyAsPossible : .prescribed
        patch.bySet = prescription.bySet
        patch.scheme = prescription.scheme
        patch.backoffPct = .some(prescription.backoffPct)
        patch.miniSets = .some(prescription.miniSets)
        patch.pauseSeconds = .some(prescription.pauseSeconds)
        patch.dropPct = .some(prescription.dropPct)
        return .updatePrescription(slotKey: prescription.slotKey, set: patch)
    }

    /// Changes for one week of one day reach the workout running that day, if
    /// there is one: its sets left change the same way the session would have.
    func applyToRunningWorkout(_ changes: [AdjustOp], program: Program, week: Int, dayKey: String) {
        guard let (log, workout, session) = running(program, week: week, dayKey: dayKey) else { return }
        log.apply(changes, to: workout, planned: session?.exercises ?? [:])
    }

    /// The same for changes just undone: its sets left go back to what the day plans without them.
    func takeBackFromRunningWorkout(_ changes: [AdjustOp], program: Program, week: Int, dayKey: String) {
        guard let (log, workout, session) = running(program, week: week, dayKey: dayKey), let session else { return }
        log.takeBack(changes, from: workout, session: session)
    }

    /// The workout under way when it is this day of this week, with the day as the week plans it now.
    private func running(_ program: Program, week: Int, dayKey: String) -> (WorkoutLog, Workout, SessionPlan?)? {
        let log = WorkoutLog(context: context, defaults: defaults)
        guard let workout = log.activeWorkout(), workout.programID == program.id, workout.dayKey == dayKey,
            program.calendar?.week(of: workout.startedAt) == week
        else { return nil }
        let day = program.current?.plan.days.first { $0.dayKey == dayKey }
        return (log, workout, day.map { sessionPlan($0, in: program, week: week) })
    }

    /// The day `workout` is, as its week plans it now, and the week's changes to it. Nil without a program.
    func session(of workout: Workout) -> (plan: SessionPlan, changes: [SessionOverride])? {
        guard let place = plan(of: workout), let program = findProgram(place.programID),
            let day = program.current?.plan.days.first(where: { $0.dayKey == place.dayKey })
        else { return nil }
        return (
            sessionPlan(day, in: program, week: place.week), program.overrides(week: place.week, dayKey: day.dayKey)
        )
    }
}

extension SessionPlan {
    /// The lift each slot runs.
    var exercises: [String: String] {
        Dictionary(slots.map { ($0.prescription.slotKey, $0.prescription.exerciseID) }) { first, _ in first }
    }
}
