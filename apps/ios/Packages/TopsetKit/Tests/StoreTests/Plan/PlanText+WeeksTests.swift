import Contracts
import Testing
import Training

@testable import Store

@Suite("Weeks written out, in words")
struct PlanTextWeeksTests {
    private let squat = Prescription(
        slotKey: "squat.1", exerciseID: "back-squat", sets: 5, reps: WireRange(min: 5, max: 5),
        target: .percentOfE1RM(70, maxLb: 315),
        byWeek: [
            WeekDose(week: 4, sets: 3, pct: 60), WeekDose(week: 2, pct: 75), WeekDose(week: 3, pct: 75),
        ])

    @Test("a line for each run of weeks, in order, in full")
    func lines() {
        #expect(PlanText.weekLines(squat, effort: .rpe) == ["Weeks 2–3: 5 × 5 · 75%", "Week 4: 3 × 5 · 60%"])
        var plain = squat
        plain.byWeek = []
        #expect(PlanText.weekLines(plain).isEmpty)
    }

    @Test("a lift with a weight for each set lists every set, in the plan and in each week")
    func eachSet() {
        let plan = WorkoutExerciseBySetTests.plan().days[0].prescriptions[0]
        #expect(PlanText.line(plan) == "65% × 5, 75% × 5, 85% × 5+ · max 315 lb")
        #expect(
            PlanText.weekLines(plan) == [
                "Week 2: 70% × 3, 80% × 3, 90% × 3+", "Week 3: 75% × 5, 85% × 3, 95% × 1+",
                "Week 4: 40% × 5, 50% × 5, 60% × 5",
            ])
        #expect(PlanText.heaviest(plan) == "85% of 315")
        #expect(PlanText.startWeight(plan, lastLb: 225) == nil)
    }

    @Test("the editor says which weeks differ and that a change holds in all of them")
    func note() {
        #expect(
            PlanText.weeksNote(squat) == "Weeks 2–4 have their own numbers. A change here holds in every week.")
        var plain = squat
        plain.byWeek = [WeekDose(week: 2, sets: 4)]
        #expect(PlanText.weeksNote(plain)?.hasPrefix("Week 2 has its own numbers.") == true)
        plain.byWeek = []
        #expect(PlanText.weeksNote(plain) == nil)
    }

    @Test("a draft's percent shows as a percent of the max, not the last workout's weight")
    func percentStart() {
        #expect(PlanText.start(squat, lastLb: 225) == "70% of 315")
    }

    @Test("a change to the weeks alone shows in the review")
    func diff() throws {
        var plan = PlanFixtures.plan
        var bench = try #require(plan.prescription("push-a.1"))
        bench.byWeek = [WeekDose(week: 2, sets: 4)]
        let at = try #require(plan.locate("push-a.1"))
        plan.days[at.day].prescriptions[at.slot] = bench
        let item = try #require(PlanDiff.items(from: PlanFixtures.plan, to: plan, exerciseName: { $0 }).first)
        #expect(item.from != item.to)
        #expect(item.to?.contains("Week 2: 4 × 6–8") == true)
        #expect(PlanText.eachWeek(plan) == "As written for each week")
        #expect(PlanText.eachWeek(PlanFixtures.plan) == PlanText.ramp(PlanFixtures.plan.ramp))
    }
}
