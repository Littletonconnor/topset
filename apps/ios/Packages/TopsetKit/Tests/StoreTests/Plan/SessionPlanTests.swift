import Contracts
import Store
import Testing

@Suite("Session plan")
struct SessionPlanTests {
    static let day = ProgramDay(
        dayKey: "push-a", name: "Push A", weekday: .wed,
        prescriptions: [
            Prescription(
                slotKey: "push-a.1", exerciseID: "barbell-bench-press", sets: 3, reps: WireRange(min: 6, max: 8),
                target: .load(lb: 185)),
            Prescription(
                slotKey: "push-a.2", exerciseID: "lateral-raise", sets: 2, reps: WireRange(min: 12, max: 15),
                target: .load(lb: 20)),
        ])

    @Test("no changes leave the day as planned")
    func unchanged() {
        let plan = SessionPlan(day: Self.day, changes: [])
        #expect(plan.slots.map(\.prescription) == Self.day.prescriptions)
        #expect(plan.slots.first?.load(from: 185) == 185)
    }

    @Test("a skip drops the slot and a swap keeps its sets")
    func skipAndSwap() {
        let plan = SessionPlan(
            day: Self.day,
            changes: [
                .skipExercise(slotKey: "push-a.2"),
                .swapExercise(slotKey: "push-a.1", exerciseID: "dumbbell-bench-press"),
            ])
        #expect(plan.slots.map(\.prescription.exerciseID) == ["dumbbell-bench-press"])
        #expect(plan.slots.first?.prescription.sets == 3)
    }

    @Test("a rest day drops every slot, and a moved day keeps them")
    func wholeDay() {
        #expect(SessionPlan(day: Self.day, changes: [.skipDay]).slots.isEmpty)
        let moved = SessionPlan(
            day: Self.day, changes: [.moveDay(to: "2026-12-17"), .changeSets(slotKey: nil, delta: -1)])
        #expect(moved.slots.map(\.prescription.sets) == [2, 1])
    }

    @Test("sets never go below one, and scaling applies to every slot when none is named")
    func setsAndLoad() {
        let plan = SessionPlan(
            day: Self.day, changes: [.changeSets(slotKey: nil, delta: -3), .scaleLoad(slotKey: nil, pct: -10)])
        #expect(plan.slots.map(\.prescription.sets) == [1, 1])
        #expect(plan.slots.first?.load(from: 200) == 180)
    }

    @Test("a set load wins over the progression's")
    func setLoad() {
        let plan = SessionPlan(
            day: Self.day,
            changes: [.scaleLoad(slotKey: "push-a.1", pct: -10), .setLoad(slotKey: "push-a.1", loadLb: 165)])
        #expect(plan.slots.first?.load(from: 200) == 165)
        #expect(plan.slots.last?.load(from: 20) == 20)
    }
}

extension SessionPlanTests {
    @Test("a lighter day stops at RPE 6, whatever the plan asked for")
    func eased() {
        var day = Self.day
        day.prescriptions[0].rpe = WireRange(min: 7, max: 9)
        day.prescriptions[1].rpe = WireRange(min: 5, max: 8)
        #expect(SessionPlan(day: day, changes: []).slots.first?.prescription.rpe == WireRange(min: 7, max: 9))
        let light = SessionPlan(day: day, changes: [], deload: true)
        #expect(light.slots.map(\.prescription.rpe) == [WireRange(min: 6, max: 6), WireRange(min: 5, max: 6)])
        #expect(day.prescriptions[0].eased.rpe?.max == 6)
    }
}
