import Contracts
import Foundation
import SwiftData
import Training

/// The rest of a running workout's plan, after a sign-in brought the workout back. The account holds the sets
/// logged and what each of those lifts was planned at, never the sets still to do, so they are planned again here. Lifts outside the program come
/// from what was kept beside the workout.
extension WorkoutLog {
    /// Gives each lift the sets it has left, and a program day the lifts not begun, in the day's order and at
    /// today's weights. Nothing is sent: a set is news to the account once it is logged.
    func planBack(_ workoutID: String, for athlete: Athlete?) {
        guard let workout = workout(workoutID), workout.status == .inProgress else { return }
        let before = workout.exercises.reduce(0) { $0 + $1.sets.count }
        for lift in workout.orderedExercises where lift.run == nil { planSetsLeft(of: lift) }
        planLiftsLeft(of: workout, for: athlete)
        addUnstarted(to: workout)
        save()
        let after = workout.exercises.reduce(0) { $0 + $1.sets.count }
        Diagnostics.note("plan brought back", area: "workout", ["sets": .int(after - before)])
    }

    /// Up to the sets the lift was planned at, each like the last one done.
    private func planSetsLeft(of lift: WorkoutExercise) {
        let have = lift.sets.count(where: \.type.isWork)
        guard have > 0, have < lift.plannedSets else { return }
        for _ in have..<lift.plannedSets { appendSet(to: lift) }
    }

    /// The lifts added outside the program and not begun, as they were left.
    private func addUnstarted(to workout: Workout) {
        guard let kept = UnstartedLifts.read(workout.id, from: defaults) else { return }
        var order = workout.orderedExercises
        for each in kept.lifts where !order.contains(where: { $0.id == each.id }) {
            guard let lift = each.remade(lastSets: stats(of: each.exerciseID)?.lastSets) else { continue }
            lift.workout = workout
            context.insert(lift)
            for (index, row) in each.sets.enumerated() {
                let prefill = Prefill.Row(
                    type: row.type, loadLb: row.loadLb, reps: row.reps, durationS: row.durationS,
                    distanceM: row.distanceM)
                insertSet(WorkoutSet(position: index + 1, row: prefill), into: lift)
            }
            order.insert(lift, at: min(max(0, each.position - 1), order.count))
        }
        tidySupersets(order)
    }

    /// The day's lifts with no set logged, each after the one the day has before it.
    private func planLiftsLeft(of workout: Workout, for athlete: Athlete?) {
        let book = ProgramBook(context: context, defaults: defaults)
        guard let plan = book.plan(of: workout), let program = book.findProgram(plan.programID),
            let day = program.current?.plan.days.first(where: { $0.dayKey == plan.dayKey })
        else { return }
        let session = book.sessionPlan(day, in: program, week: plan.week)
        var order = workout.orderedExercises
        var place = 0
        for slot in session.slots {
            if let there = order.firstIndex(where: { $0.slotKey == slot.prescription.slotKey }) {
                place = there + 1
                if order[there].superset == nil { order[there].restSeconds = slot.prescription.restSeconds }
                continue
            }
            guard let exercise = Catalog.exercise(slot.prescription.exerciseID) else { continue }
            let lift = add(exercise, to: workout, slot: slot, position: place + 1)
            if athlete?.preferences?.suggestWarmups == true { fillWarmUps(lift) }
            order.insert(lift, at: place)
            place += 1
        }
        for (index, lift) in order.enumerated() { lift.position = index + 1 }
        markDeload(workout, plan: session, program: program)
        tidySupersets(order)
    }
}
