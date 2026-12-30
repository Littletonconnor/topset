import Contracts
import Foundation
import SwiftData
import Training

/// Do this again: a past workout started fresh. Not a template: the lifts,
/// their order, their supersets and how many sets each had carry over, and
/// every weight and rep comes from the lift's latest numbers, the same way a
/// lift added by hand gets them, never the old loads. A HIIT workout's moves keep
/// their weight, time and note, since nothing works out new ones. In the program's deload
/// week it is a lighter session, as every workout that week is.
extension WorkoutLog {
    /// Starts a workout like `past`, or nil while another is running: there is
    /// only ever one. Lifts with no working set logged in `past` are left out.
    /// - Parameter size: how much of it to do today; it is whole again next time.
    @discardableResult
    public func again(
        _ past: Workout, for athlete: Athlete?, at date: Date = .now, size: WorkoutSize = .init()
    ) -> Workout? {
        let watch = Stopwatch()
        guard activeWorkout() == nil else { return nil }
        let workout = start(name: past.name, at: date)
        let kept = size.minutes.map { ShortWorkout(planned(past, for: athlete), minutes: $0) }
        let keptSets = kept.map { Dictionary($0.day.prescriptions.map { ($0.slotKey, $0.sets) }) { first, _ in first } }
        for old in past.orderedExercises {
            let all = old.sets.count(where: { $0.type.isWork && $0.isLogged })
            let done = size.sets == .two ? min(all, ProgramCalendar.easySets) : all
            guard done > 0, let exercise = Catalog.exercise(old.exerciseID) else { continue }
            if let keptSets, keptSets[old.id] == nil { continue }
            if let circuit = old.circuit, let move = HIITMove(old) {
                let entry = enter(move, rounds: done, rests: circuit, in: workout)
                entry.superset = old.superset
                continue
            }
            let entry = add(exercise, to: workout, for: athlete)
            matchWorkingSets(of: entry, to: keptSets?[old.id] ?? done)
            entry.superset = old.superset
            entry.supersetRestSeconds = old.supersetRestSeconds
        }
        // A short day can leave one lift of a superset.
        tidySupersets(workout.orderedExercises)
        ShortMemory(defaults).repeats(workout.id, of: past.id)
        if size.minutes != nil || size.sets == .two { ShortMemory(defaults).cut(workout.id) }
        if let deload = deloadWeek(on: date) { ease(workout, by: deload, wasLighter: past.deload) }
        commit(workout, at: date)
        Diagnostics.timing(
            "workout started again", area: "workout", watch.wait(budget: Budget.openWorkout),
            ["lifts": .int(workout.exercises.count)])
        return workout
    }

    /// The running program's deload, when the date is in a week that has one.
    private func deloadWeek(on date: Date) -> PlanDeload? {
        guard let program = ProgramBook(context: context).activeProgram(), let calendar = program.calendar,
            calendar.isInProgram(date), let deload = program.current?.plan.deload,
            deload.weeks.contains(calendar.week(of: date)), !calendar.isEasy(week: calendar.week(of: date))
        else { return nil }
        return deload
    }

    /// The deload's lighter weights, fewer sets and easier effort, with the reason on each lift.
    private func ease(_ workout: Workout, by deload: PlanDeload, wasLighter: Bool) {
        workout.deload = true
        for entry in workout.orderedExercises {
            for change in SessionPlan.deloadChanges(deload) {
                // A lighter workout repeated already has the fewer sets.
                if wasLighter, case .changeSets = change { continue }
                apply(change, to: entry)
            }
            entry.rpeMin = entry.rpeMin.map { min($0, Prescription.easedRPE) }
            entry.rpeMax = entry.rpeMax.map { min($0, Prescription.easedRPE) }
            entry.targetReason = Self.deloadReason(deload)
        }
    }

    /// More sets copy the last; fewer drop working sets from the end.
    private func matchWorkingSets(of entry: WorkoutExercise, to count: Int) {
        let working = entry.orderedSets.filter { $0.type.isWork }
        if working.count < count {
            for _ in working.count..<count { appendSet(to: entry) }
        } else {
            for set in working.suffix(working.count - count) { context.delete(set) }
        }
        entry.plannedSets = count
    }
}
