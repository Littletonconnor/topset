import Contracts
import Testing

@testable import Store

@Suite("Plan text")
struct PlanTextTests {
    @Test("prescriptions read the house way")
    func lines() {
        #expect(PlanText.line(PlanFixtures.slot("a.1", "x", load: 185)) == "3 × 6–8 · 185 lb")
        let timed = Prescription(slotKey: "a.2", exerciseID: "plank", sets: 3, reps: nil, target: .time(seconds: 45))
        #expect(PlanText.line(timed) == "3 × 45 s")
        var backOffs = PlanFixtures.slot("a.3", "x", load: 185)
        backOffs.scheme = .topBackoff
        backOffs.backoffPct = 10
        #expect(PlanText.line(backOffs) == "3 × 6–8 · 185 lb · back-offs 10% lighter")
        #expect(PlanText.rest(150) == "2:30")
        #expect(PlanText.rest(60) == "1:00")
        #expect(PlanText.rpe(WireRange(min: 7, max: 8)) == "@ 7–8")
    }

    @Test("a starting weight comes from your own sets first, then the plan, then the RPE to aim for")
    func start() {
        let loaded = PlanFixtures.slot("a.1", "x", load: 185)
        #expect(PlanText.start(loaded, lastLb: 195) == "195 lb")
        #expect(PlanText.start(loaded, lastLb: nil) == "185 lb")
        let byEffort = Prescription(
            slotKey: "a.2", exerciseID: "x", sets: 3, reps: WireRange(min: 8, max: 10), target: .rpe,
            rpe: WireRange(min: 8, max: 8))
        #expect(PlanText.start(byEffort, lastLb: nil) == "@ 8")
        #expect(PlanText.start(byEffort, lastLb: 135) == "135 lb")
        let timed = Prescription(slotKey: "a.3", exerciseID: "plank", sets: 3, reps: nil, target: .time(seconds: 45))
        #expect(PlanText.start(timed, lastLb: 20) == nil)
    }

    @Test("a day's summary counts exercises, sets and minutes")
    func summary() {
        let day = PlanFixtures.plan.days[0]
        // 9 sets × (45 + 120) s = 1485 s ≈ 25 min.
        #expect(PlanText.summary(day) == "3 exercises · 9 sets · ~25 min")
    }

    @Test("deload weeks read as a list")
    func deload() {
        #expect(PlanText.deload(nil) == "When lifts stall")
        #expect(PlanText.deload(PlanDeload(weeks: [6])) == "Week 6")
        #expect(PlanText.deload(PlanDeload(weeks: [8, 4])) == "Weeks 4 and 8")
    }
}
