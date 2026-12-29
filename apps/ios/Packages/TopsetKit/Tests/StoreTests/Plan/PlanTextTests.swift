import Contracts
import Testing
import Training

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
        #expect(PlanText.line(backOffs) == "3 × 6–8 · 185 lb · back-offs 165 lb")
        backOffs.target = .rpe
        backOffs.rpe = nil
        #expect(PlanText.line(backOffs) == "3 × 6–8 · back-offs 10% lighter")
        #expect(PlanText.rest(150) == "2:30")
        #expect(PlanText.rest(60) == "1:00")
    }

    @Test("a distance reads in the unit the exercise shows it in")
    func distances() {
        func text(_ exercise: String, _ meters: Double, _ max: Double? = nil) -> String {
            PlanText.setsAndReps(
                Prescription(
                    slotKey: "a.1", exerciseID: exercise, sets: 1, reps: nil,
                    target: .distance(meters: meters, maxMeters: max)))
        }
        #expect(text("spin-bike", 1609.344) == "1 × 1 mi")
        #expect(text("spin-bike", 1609.344, 3218.688) == "1 × 1–2 mi")
        #expect(text("farmer-s-carry", 36.576, 54.864) == "1 × 40–60 yd")
        #expect(text("rowing-machine", 2000) == "1 × 2,000 m")
    }

    @Test("a plan's effort reads as RPE, or as reps left in a lifter's first year")
    func effort() {
        let slot = Prescription(
            slotKey: "a.4", exerciseID: "x", sets: 3, reps: WireRange(min: 4, max: 6), target: .rpe,
            rpe: WireRange(min: 6, max: 6))
        #expect(PlanText.work(slot, effort: .rpe) == "3 × 4–6 @ 6")
        #expect(PlanText.work(slot, effort: .repsLeft) == "3 × 4–6, 4+ left")
        #expect(PlanText.load(slot, effort: .repsLeft) == "4+ left")
        #expect(PlanText.start(slot, lastLb: nil, effort: .repsLeft) == "4+ left")
        #expect(PlanText.startWeight(slot, lastLb: nil) == nil)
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

    @Test("a pull-up with nothing added reads BW, never 0 lb")
    func bodyweight() {
        var pullUp = PlanFixtures.slot("a.1", "pull-up", load: 0)
        #expect(PlanText.startWeight(pullUp, lastLb: nil) == "BW")
        #expect(PlanText.load(pullUp) == "BW")
        #expect(PlanText.startWeight(pullUp, lastLb: 25) == "25 lb")
        pullUp.target = .bodyweight(addedLb: 0)
        #expect(PlanText.load(pullUp) == "BW")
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

    @Test("length, deload and progression read as one line")
    func shape() {
        var plan = ProgramSpec(
            name: "", goal: "muscle", weeks: 8, deload: PlanDeload(weeks: [6]), progression: .double(), days: [])
        #expect(PlanText.shape(plan) == "8 weeks, lighter in week 6, Topset raises the weights")
        plan.deload = nil
        plan.progression = .fixed
        #expect(PlanText.shape(plan) == "8 weeks, lighter when lifts stall, weights stay where you set them")
        plan.weeks = 1
        plan.deload = PlanDeload(weeks: [1])
        plan.ramp = true
        plan.progression = .ai()
        #expect(
            PlanText.shape(plan) == "1 week, lighter in week 1, effort builds each week, your AI raises the weights")
    }
}
