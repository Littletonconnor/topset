import Contracts
import Testing

@testable import Store

@Suite("Plan diff")
struct PlanDiffTests {
    let plan = PlanFixtures.plan

    @Test("nothing changed is no items")
    func same() {
        #expect(PlanDiff.items(from: plan, to: plan, exerciseName: { $0 }).isEmpty)
    }

    @Test("swaps, updates, removals and order each count once")
    func counts() throws {
        var bench = try #require(plan.prescription("push-a.1"))
        bench.sets = 4
        let next = try plan.applying([
            .updatePrescription(slotKey: "push-a.1", set: PrescriptionPatch(sets: 4)),
            .swapExercise(slotKey: "push-a.2", exerciseID: "low-incline-dumbbell-bench-press", with: nil),
            .removeExercise(slotKey: "push-a.3"),
        ])
        let items = PlanDiff.items(from: plan, to: next, exerciseName: { $0 })
        #expect(items.map(\.kind) == [.removed, .updated, .swapped])
        #expect(items[1].from == "barbell-bench-press · 3 × 6–8 · 185 lb")
        #expect(items[1].to == "barbell-bench-press · 4 × 6–8 · 185 lb")
        #expect(PlanDiff.count(from: plan, to: next) == 3)
    }

    @Test("switching the weekly build on is one item under how weights go up")
    func ramp() {
        var next = plan
        next.ramp = !plan.ramp
        let items = PlanDiff.items(from: plan, to: next, exerciseName: { $0 })
        #expect(items.map(\.kind) == [.progressionChanged])
        #expect(items.first?.to == PlanText.ramp(next.ramp))
    }

    @Test("switching to any days is one item and clears every weekday")
    func anyDays() throws {
        let next = try plan.applying([.setSchedule(.anyDays)])
        #expect(next.days.allSatisfy { $0.weekday == nil })
        let items = PlanDiff.items(from: plan, to: next, exerciseName: { $0 })
        #expect(items.map(\.kind) == [.scheduleChanged])
        #expect(items.first?.to == PlanText.schedule(.anyDays, days: plan.days.count))
    }

    @Test("a new order is one item")
    func reordered() throws {
        let next = try plan.applying([.reorder(dayKey: "push-a", slotKeys: ["push-a.2", "push-a.1", "push-a.3"])])
        #expect(PlanDiff.items(from: plan, to: next, exerciseName: { $0 }).map(\.kind) == [.reordered])
    }

    @Test("the change log line names one change, or counts several")
    func sentence() throws {
        let one = try plan.applying([.removeExercise(slotKey: "push-a.3")])
        let items = PlanDiff.items(from: plan, to: one, exerciseName: { $0 == "cable-fly" ? "Cable Fly" : $0 })
        #expect(PlanDiff.sentence(items) == "Removed Cable Fly from Push A")
        let many = try plan.applying([.removeExercise(slotKey: "push-a.3"), .setWeeks(10)])
        #expect(
            PlanDiff.sentence(PlanDiff.items(from: plan, to: many, exerciseName: { $0 }))
                == "2 changes to Program and Push A")
    }
}
