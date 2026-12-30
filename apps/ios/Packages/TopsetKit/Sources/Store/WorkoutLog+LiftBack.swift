import Contracts
import Foundation
import SwiftData
import Training

/// Whole lifts that come back to a running workout when the change that took them out is undone.
extension WorkoutLog {
    /// A lift a change left out, in its place in the day.
    func bringBack(_ slot: SessionPlan.Slot, to workout: Workout, session: SessionPlan) {
        guard let exercise = Catalog.exercise(slot.prescription.exerciseID) else { return }
        var order = workout.orderedExercises.filter { !$0.isDeleted }
        let earlier = Set(session.slots.prefix { $0 != slot }.map(\.prescription.slotKey))
        let index = order.lastIndex { $0.slotKey.map(earlier.contains) ?? false }.map { $0 + 1 } ?? 0
        let lift = add(exercise, to: workout, slot: slot, position: index + 1)
        order.insert(lift, at: index)
        pairAgain(lift, slot: slot, session: session, in: order)
        tidySupersets(order)
        if lifter?.preferences?.suggestWarmups == true { fillWarmUps(lift) }
    }

    /// The lifts it is a superset with went on alone while it was out.
    private func pairAgain(
        _ lift: WorkoutExercise, slot: SessionPlan.Slot, session: SessionPlan, in order: [WorkoutExercise]
    ) {
        guard let letter = slot.prescription.superset else { return }
        let partners = Set(session.slots.filter { $0.prescription.superset == letter }.map(\.prescription.slotKey))
        for other in order where other.superset == nil && other.slotKey.map(partners.contains) ?? false {
            other.superset = letter
            other.supersetRestSeconds = lift.supersetRestSeconds
        }
    }

    /// The planned lift takes back the sets left of the one a change put in its place, along with the sets of it
    /// done before the change.
    /// - Parameter delta: the sets the same change added.
    func swapBack(_ swapped: WorkoutExercise, to slot: SessionPlan.Slot, delta: Int) {
        guard let workout = swapped.workout, let exercise = Catalog.exercise(slot.prescription.exerciseID),
            case let left = swapped.work.count(where: { !$0.isLogged }), left > 0
        else { return }
        var order = workout.orderedExercises.filter { !$0.isDeleted }
        let begun = order.last {
            $0.slotKey == nil && $0.exerciseID == exercise.id && $0.sets.contains(where: \.isLogged)
        }
        let done = begun?.work.count ?? 0
        let count = max(1, left - delta)
        let plan = planned(exercise, slot: slot, on: workout.startedAt)
        let lift = begun ?? plan.lift
        if begun == nil {
            lift.workout = workout
            context.insert(lift)
            order.insert(lift, at: (order.firstIndex { $0.id == swapped.id } ?? order.count - 1) + 1)
        }
        let first = (lift.orderedSets.last?.position ?? 0) + 1
        for (index, set) in plan.sets.dropFirst(done).prefix(count).enumerated() {
            set.position = first + index
            insertSet(set, into: lift)
        }
        while lift.work.count < done + count { appendSet(to: lift) }
        lift.plannedSets = done + count
        takePlace(lift, of: swapped)
        if leave(swapped) { order.removeAll { $0.id == swapped.id } }
        tidySupersets(order)
        if begun == nil, lifter?.preferences?.suggestWarmups == true { fillWarmUps(lift) }
    }

    /// The slot and the place in a superset pass from one lift to another.
    private func takePlace(_ lift: WorkoutExercise, of other: WorkoutExercise) {
        lift.slotKey = other.slotKey
        lift.superset = other.superset
        lift.supersetRestSeconds = other.supersetRestSeconds
        other.slotKey = nil
        other.superset = nil
        other.supersetRestSeconds = nil
    }

    /// Ends a lift at the sets done. True when there were none and it is gone.
    private func leave(_ lift: WorkoutExercise) -> Bool {
        let logged = lift.sets.count(where: \.isLogged)
        guard logged > 0 else {
            context.delete(lift)
            return true
        }
        for set in lift.sets where !set.isLogged { context.delete(set) }
        lift.plannedSets = logged
        return false
    }
}
