import Contracts
import Foundation
import Store
import SwiftUI
import Training

/// Adding, changing, moving and pairing the exercises in a draft's days.
extension PlanDraft {
    /// Adds exercises to the end of a day, at most 15 a day; returns the new slots.
    @discardableResult
    func add(_ exercises: [CatalogExercise], to dayKey: String) -> [Prescription] {
        guard let index = dayIndex(dayKey) else { return [] }
        var added: [Prescription] = []
        for exercise in exercises where plan.days[index].prescriptions.count < 15 {
            let taken = PlanKeys.slotKeys(of: plan.days).union(original.map { PlanKeys.slotKeys(of: $0.days) } ?? [])
            let slot = prescription(for: exercise, dayKey: dayKey, taken: taken)
            plan.days[index].prescriptions.append(slot)
            added.append(slot)
        }
        return added
    }

    func update(_ prescription: Prescription) {
        guard let at = plan.locate(prescription.slotKey) else { return }
        let before = plan.days[at.day].prescriptions[at.slot]
        plan.days[at.day].prescriptions[at.slot] = prescription.settled(from: before)
    }

    func remove(_ slotKey: String) {
        guard let at = plan.locate(slotKey) else { return }
        let removed = plan.days[at.day].prescriptions.remove(at: at.slot)
        // A superset of one is no superset.
        if let letter = removed.superset {
            for index in plan.days[at.day].prescriptions.indices
            where plan.days[at.day].prescriptions[index].superset == letter {
                plan.days[at.day].prescriptions[index].superset = nil
            }
        }
    }

    func move(in dayKey: String, from source: IndexSet, to destination: Int) {
        guard let index = dayIndex(dayKey) else { return }
        plan.days[index].prescriptions.move(fromOffsets: source, toOffset: destination)
    }

    /// Swaps the exercise in a slot, keeping its sets and reps. The load comes
    /// from the new exercise's history, or is left to RPE; a hold, carry or
    /// piece of cardio takes its starting time or distance instead of reps.
    func swap(_ slotKey: String, to exercise: CatalogExercise) {
        guard var prescription = plan.prescription(slotKey) else { return }
        let start = SlotStart(
            exercise, reps: prescription.reps, fallback: startingReps(exercise), loadLb: startingLoad(exercise.id))
        prescription.exerciseID = exercise.id
        prescription.reps = start.reps
        prescription.bySet = []
        if prescription.target.percent != nil {
            // The percent and its last set belong to the old lift's max.
            prescription.amrapLast = false
            prescription.rpe = prescription.rpe ?? WireRange(min: 8, max: 8)
        }
        prescription.target = start.target
        update(prescription)
    }

    /// Moves an exercise to the end of another day. Slots belong to their day,
    /// so it takes a new key there.
    func moveSlot(_ slotKey: String, toDay dayKey: String) {
        guard let at = plan.locate(slotKey), let target = dayIndex(dayKey), at.day != target,
            plan.days[target].prescriptions.count < 15
        else { return }
        var moved = plan.days[at.day].prescriptions.remove(at: at.slot)
        moved.superset = nil
        let taken = PlanKeys.slotKeys(of: plan.days).union(original.map { PlanKeys.slotKeys(of: $0.days) } ?? [])
        moved.slotKey = PlanKeys.nextSlotKey(dayKey: dayKey, taken: taken.union([slotKey]))
        plan.days[target].prescriptions.append(moved)
    }

    /// Makes or edits a superset in one day, as the superset sheet left it:
    /// the slots in the order they're done, moved together to where the first
    /// of them stood, under one letter, the last one resting for the round:
    /// as set, or by the lifter's setting for nil.
    /// Slots that were in it and aren't any more go back on their own; fewer
    /// than two slots ungroups.
    func arrangeSuperset(_ slotKeys: [String], previous: [String] = [], restSeconds: Int?) {
        guard let anchor = (slotKeys + previous).first, let at = plan.locate(anchor) else { return }
        var slots = plan.days[at.day].prescriptions
        let chosen = slotKeys.filter { key in slots.contains { $0.slotKey == key } }
        let letter =
            slots.first { (chosen + previous).contains($0.slotKey) && $0.superset != nil }?.superset
            ?? Self.freeLetter(in: slots)
        for index in slots.indices where slots[index].superset == letter || previous.contains(slots[index].slotKey) {
            slots[index].superset = nil
        }
        guard chosen.count >= 2 else {
            plan.days[at.day].prescriptions = slots
            return
        }
        let before = slots.prefix { !chosen.contains($0.slotKey) }.count
        var group = chosen.compactMap { key in slots.first { $0.slotKey == key } }
        for index in group.indices {
            group[index].superset = letter
            if index == group.count - 1 { group[index].restSeconds = restSeconds }
        }
        var others = slots.filter { !chosen.contains($0.slotKey) }
        others.insert(contentsOf: group, at: min(before, others.count))
        plan.days[at.day].prescriptions = others
    }

    /// Back to separate exercises; their order stays.
    func ungroup(_ slotKey: String) {
        guard let at = plan.locate(slotKey), let letter = plan.days[at.day].prescriptions[at.slot].superset else {
            return
        }
        for index in plan.days[at.day].prescriptions.indices
        where plan.days[at.day].prescriptions[index].superset == letter {
            plan.days[at.day].prescriptions[index].superset = nil
        }
    }

    /// The slots of the superset a slot is in, in order; just the slot when it's on its own.
    func supersetSlots(of slotKey: String) -> [Prescription] {
        guard let at = plan.locate(slotKey) else { return [] }
        let slots = plan.days[at.day].prescriptions
        guard let letter = slots[at.slot].superset else { return [slots[at.slot]] }
        return slots.filter { $0.superset == letter }
    }

    /// The first letter no superset in the day uses.
    static func freeLetter(in slots: [Prescription]) -> String {
        let used = Set(slots.compactMap(\.superset))
        return SupersetOrder.letters.first { !used.contains($0) } ?? "Z"
    }

    /// A new exercise's plan: three sets in the goal's rep range at RPE 8
    /// (or a hold's seconds, a carry's or cardio's distance), and a load from history when there is one.
    private func prescription(for exercise: CatalogExercise, dayKey: String, taken: Set<String>) -> Prescription {
        let start = SlotStart(exercise, reps: nil, fallback: startingReps(exercise), loadLb: startingLoad(exercise.id))
        return Prescription(
            slotKey: PlanKeys.nextSlotKey(dayKey: dayKey, taken: taken),
            exerciseID: exercise.id,
            sets: StartingPlan.sets,
            reps: start.reps,
            target: start.target,
            rpe: WireRange(min: 8, max: 8)
        )
    }

    /// The goal's rep range for an exercise that has none yet.
    private func startingReps(_ exercise: CatalogExercise) -> WireRange {
        let reps = StartingPlan.reps(goal: goal, experience: experience, mechanic: exercise.mechanic)
        return WireRange(min: reps.min, max: reps.max)
    }
}
