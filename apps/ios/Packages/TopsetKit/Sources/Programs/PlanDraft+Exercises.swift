import Contracts
import Foundation
import Store
import SwiftUI
import Training

/// Adding, changing, moving and pairing the exercises in a draft's days.
extension PlanDraft {
    func add(_ exercises: [CatalogExercise], to dayKey: String) {
        guard let index = dayIndex(dayKey) else { return }
        for exercise in exercises where plan.days[index].prescriptions.count < 15 {
            let taken = PlanKeys.slotKeys(of: plan.days).union(original.map { PlanKeys.slotKeys(of: $0.days) } ?? [])
            plan.days[index].prescriptions.append(prescription(for: exercise, dayKey: dayKey, taken: taken))
        }
    }

    func update(_ prescription: Prescription) {
        guard let at = plan.locate(prescription.slotKey) else { return }
        plan.days[at.day].prescriptions[at.slot] = prescription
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

    /// Pairs an exercise with the one after it, or splits the pair.
    func toggleSuperset(_ slotKey: String) {
        guard let at = plan.locate(slotKey) else { return }
        let slots = plan.days[at.day].prescriptions
        if let letter = slots[at.slot].superset {
            for index in slots.indices where slots[index].superset == letter {
                plan.days[at.day].prescriptions[index].superset = nil
            }
            return
        }
        guard at.slot + 1 < slots.count, slots[at.slot + 1].superset == nil else { return }
        let used = Set(slots.compactMap(\.superset))
        let letter = ["A", "B", "C", "D", "E", "F", "G"].first { !used.contains($0) } ?? "A"
        plan.days[at.day].prescriptions[at.slot].superset = letter
        plan.days[at.day].prescriptions[at.slot + 1].superset = letter
    }

    /// The exercise after a slot in its day, which Superset pairs it with.
    func next(after slotKey: String) -> Prescription? {
        guard let at = plan.locate(slotKey), at.slot + 1 < plan.days[at.day].prescriptions.count else { return nil }
        return plan.days[at.day].prescriptions[at.slot + 1]
    }

    /// A new exercise's plan: three sets in the goal's rep range at RPE 8
    /// (or a hold's seconds, a carry's or cardio's distance), the default
    /// rest, and a load from history when there is one.
    private func prescription(for exercise: CatalogExercise, dayKey: String, taken: Set<String>) -> Prescription {
        let start = SlotStart(exercise, reps: nil, fallback: startingReps(exercise), loadLb: startingLoad(exercise.id))
        return Prescription(
            slotKey: PlanKeys.nextSlotKey(dayKey: dayKey, taken: taken),
            exerciseID: exercise.id,
            sets: StartingPlan.sets,
            reps: start.reps,
            target: start.target,
            rpe: WireRange(min: 8, max: 8),
            restSeconds: Catalog.defaultRest(exercise.id)
        )
    }

    /// The goal's rep range for an exercise that has none yet.
    private func startingReps(_ exercise: CatalogExercise) -> WireRange {
        let reps = StartingPlan.reps(goal: goal, experience: experience, mechanic: exercise.mechanic)
        return WireRange(min: reps.min, max: reps.max)
    }
}
