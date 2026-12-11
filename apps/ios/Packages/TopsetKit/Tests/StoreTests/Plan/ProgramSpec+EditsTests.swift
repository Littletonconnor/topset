import Contracts
import Testing

@testable import Store

@Suite("Plan edits")
struct PlanEditsTests {
    let plan = PlanFixtures.plan

    @Test("a swap keeps the slot and applies its sets and reps")
    func swap() throws {
        let next = try plan.applying([
            .swapExercise(
                slotKey: "push-a.2", exerciseID: "low-incline-barbell-bench-press",
                with: PrescriptionPatch(reps: .some(WireRange(min: 6, max: 8)), target: .load(lb: 155)))
        ])
        let slot = try #require(next.prescription("push-a.2"))
        #expect(slot.exerciseID == "low-incline-barbell-bench-press")
        #expect(slot.target == .load(lb: 155))
        #expect(slot.sets == 3)
    }

    @Test("adding puts the exercise after the named slot with a fresh key")
    func add() throws {
        let added = PlanFixtures.slot("", "lateral-raise")
        let next = try plan.applying([.addExercise(dayKey: "push-a", afterSlotKey: "push-a.1", prescription: added)])
        #expect(next.days[0].prescriptions.map(\.slotKey) == ["push-a.1", "push-a.4", "push-a.2", "push-a.3"])
    }

    @Test("a reorder must name every slot once")
    func reorder() throws {
        let next = try plan.applying([.reorder(dayKey: "push-a", slotKeys: ["push-a.3", "push-a.1", "push-a.2"])])
        #expect(next.days[0].prescriptions.map(\.exerciseID).first == "cable-fly")
        #expect(throws: PlanEditError.reorderMismatch("push-a")) {
            try plan.applying([.reorder(dayKey: "push-a", slotKeys: ["push-a.1"])])
        }
    }

    @Test("a day never loses its last exercise, and unknown keys are refused")
    func limits() {
        #expect(throws: PlanEditError.outOfLimits) { try plan.applying([.removeExercise(slotKey: "legs-a.1")]) }
        #expect(throws: PlanEditError.noSuchSlot("push-a.9")) {
            try plan.applying([.removeExercise(slotKey: "push-a.9")])
        }
        #expect(throws: PlanEditError.noSuchDay("pull-a")) { try plan.applying([.removeDay(dayKey: "pull-a")]) }
    }

    @Test("program settings change in place")
    func settings() throws {
        let next = try plan.applying([.setWeeks(10), .setDeload(nil), .setProgression(.fixed)])
        #expect(next.weeks == 10)
        #expect(next.deload == nil)
        #expect(next.progression == .fixed)
    }
}

/// A small Upper/Lower plan the plan tests share.
enum PlanFixtures {
    static func slot(_ key: String, _ exercise: String, sets: Int = 3, load: Double = 100) -> Prescription {
        Prescription(
            slotKey: key, exerciseID: exercise, sets: sets, reps: WireRange(min: 6, max: 8), target: .load(lb: load),
            rpe: WireRange(min: 8, max: 8), restSeconds: 120)
    }

    static let plan = ProgramSpec(
        name: "Upper/Lower",
        goal: "muscle",
        weeks: 8,
        startOn: "2026-11-30",
        deload: PlanDeload(weeks: [6]),
        days: [
            ProgramDay(
                dayKey: "push-a", name: "Push A", weekday: .wed,
                prescriptions: [
                    slot("push-a.1", "barbell-bench-press", load: 185),
                    slot("push-a.2", "incline-dumbbell-bench-press", load: 65),
                    slot("push-a.3", "cable-fly", load: 35),
                ]),
            ProgramDay(
                dayKey: "legs-a", name: "Legs A", weekday: .mon,
                prescriptions: [slot("legs-a.1", "back-squat", load: 275)]),
        ]
    )
}
