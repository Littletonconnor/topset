import Contracts
import Foundation
import SwiftData
import Training

/// All of it: a workout cut to the time left is whole again.
extension WorkoutLog {
    /// Puts back every lift and set the cut took, where each was. Sets logged since stay, and what comes back
    /// takes the changes made to the day meanwhile, as the rest of the workout did.
    public func undo(_ cut: WorkoutCut) {
        let workout = cut.workout
        guard workout.status == .inProgress else { return }
        let since = ChangesSince(cut, in: ProgramBook(context: context, defaults: defaults))
        var order = workout.orderedExercises
        for entry in cut.removed where !order.contains(where: { $0.id == entry.lift.id }) {
            let lift = entry.lift
            // Right after the nearest lift that came before it and is still there.
            let earlier = Set(cut.order.prefix { $0 != lift.id })
            let index = order.lastIndex { earlier.contains($0.id) }.map { $0 + 1 } ?? 0
            lift.workout = workout
            context.insert(lift)
            for set in entry.sets { insertSet(set, into: lift) }
            order.insert(lift, at: index)
        }
        let removed = Set(cut.removed.map(\.lift.id))
        for lift in order {
            guard let was = cut.before[lift.id], lift.slotKey == was.slotKey, !since.skips(was.slotKey) else {
                continue
            }
            // A lift that was out takes the changes whole, below.
            let delta = removed.contains(lift.id) ? 0 : since.setsDelta(was.slotKey)
            lift.plannedSets = max(1, was.plannedSets + delta)
            lift.superset = was.superset
            lift.supersetRestSeconds = was.supersetRestSeconds
        }
        putBackSets(cut, since: since)
        tidySupersets(order)
        catchUp(cut.removed.compactMap(\.lift.slotKey), since: since, in: workout)
        ShortMemory(defaults).undo(workout.id)
        commit(workout)
    }

    /// The sets of the lifts that stayed. Another lift may have the slot by now, and then they are sets of that one.
    private func putBackSets(_ cut: WorkoutCut, since: ChangesSince) {
        for (liftID, taken) in Dictionary(grouping: cut.sets, by: \.liftID) {
            let slotKey = cut.before[liftID]?.slotKey
            guard !since.skips(slotKey) else { continue }
            let own = cut.workout.exercises.first { !$0.isDeleted && $0.id == liftID }
            let holder = slotKey.flatMap { Self.lift(in: $0, of: cut.workout) }
            if let holder, holder.id != liftID {
                for _ in taken { appendSet(to: holder) }
                holder.plannedSets += taken.count
                continue
            }
            guard let own else { continue }
            let there = Set(own.sets.map(\.id))
            let back = taken.filter { !there.contains($0.set.id) }
            for each in back { insertSet(each.set.remade(), into: own) }
            if let slotKey, since.movesLoads(slotKey), let slot = since.slot(slotKey),
                slot.prescription.exerciseID == own.exerciseID
            {
                toPlannedLoads(own, slot: slot, only: Set(back.map(\.set.id)))
            }
        }
    }

    /// Lifts that were out while the day changed take the changes now.
    private func catchUp(_ slotKeys: [String], since: ChangesSince, in workout: Workout) {
        guard let session = since.session, !slotKeys.isEmpty else { return }
        let slots = Set(slotKeys)
        if !since.undone.isEmpty { takeBack(since.undone, from: workout, session: session, slots: slots) }
        if !since.made.isEmpty { apply(since.made, to: workout, planned: session.exercises, slots: slots) }
    }
}

/// The changes to a workout's day made, and undone, since it was cut.
@MainActor
private struct ChangesSince {
    let session: SessionPlan?
    let made: [AdjustOp]
    let undone: [AdjustOp]

    init(_ cut: WorkoutCut, in book: ProgramBook) {
        let now = book.session(of: cut.workout)
        session = now?.plan
        let changes = now?.changes ?? []
        let known = Set(changes.map(\.id))
        made = changes.filter { !cut.changes.contains($0.id) }.flatMap(\.changes)
        undone = cut.changes.subtracting(known).sorted().compactMap(book.findOverride).flatMap(\.changes)
    }

    func slot(_ key: String) -> SessionPlan.Slot? { session?.slots.first { $0.prescription.slotKey == key } }

    func skips(_ key: String?) -> Bool { touching(key, in: made).contains(where: \.skips) }

    func movesLoads(_ key: String) -> Bool { touching(key, in: made + undone).contains(where: \.isLoad) }

    func setsDelta(_ key: String?) -> Int {
        let sum = { (changes: [AdjustOp]) in touching(key, in: changes).reduce(0) { $0 + $1.setsDelta } }
        return sum(made) - sum(undone)
    }

    private func touching(_ key: String?, in changes: [AdjustOp]) -> [AdjustOp] {
        guard let key else { return [] }
        return changes.filter { $0.touches(key) }
    }
}
