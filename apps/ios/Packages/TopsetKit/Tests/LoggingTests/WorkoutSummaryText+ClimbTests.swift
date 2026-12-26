import Store
import Testing
import Training

@testable import Logging

@Suite("Workout complete: one set at a time")
struct WorkoutSummaryClimbTests {
    /// Lateral raises, 3 × 8–12 @ 8, with set 1 or more a step up at 20.
    private func raises(
        _ today: [(load: Double, reps: Int)], next load: Double, _ decision: NextTargetResult.Decision,
        _ climb: Climb = Climb()
    ) -> WorkoutResult.NextTime {
        WorkoutResult.NextTime(
            exerciseID: "dumbbell-lateral-raise", name: "Dumbbell Lateral Raise", loadLb: load,
            reps: Bounds(min: 8, max: 12), because: "From the rule.", decision: decision,
            sets: today.map { SetInput(type: .working, loadLb: $0.load, reps: $0.reps, rpe: 8) }, plannedSets: 3,
            rpe: Bounds(min: 7, max: 8), climb: climb)
    }

    private func first(_ sets: Int) -> Climb {
        Climb(firstSets: FirstSets(sets: sets, loadLb: 20, reps: Bounds(min: 5, max: 8)))
    }

    @Test("set 1 goes up: its weight, how far, why, and what sends set 2 after it")
    func setOne() {
        let next = raises([(15, 15), (15, 15), (15, 15)], next: 15, .addLoad, first(1))
        #expect(WorkoutSummaryText.target(next) == .init(value: "20", unit: "lb", detail: "on set 1"))
        #expect(WorkoutSummaryText.change(next) == .up("5 lb"))
        #expect(WorkoutSummaryText.why(next) == "One set is ready for 20 lb. All three aren't yet.")
        let goal = WorkoutSummaryText.Goal(label: "Then", text: "Set 2 moves up once set 1 reaches 8 reps.")
        #expect(WorkoutSummaryText.goal(next) == goal)
    }

    @Test("set 1 stays up: the same weight, and the rule's own line says what comes next")
    func stays() {
        let next = raises([(20, 6), (15, 15), (15, 15)], next: 15, .addReps, first(1))
        #expect(WorkoutSummaryText.change(next) == .same)
        #expect(WorkoutSummaryText.why(next) == "From the rule.")
        #expect(WorkoutSummaryText.goal(next) == nil)
    }

    @Test("set 2 follows, then every set catches up: each is 5 lb up")
    func follows() {
        let second = raises([(20, 8), (15, 15), (15, 15)], next: 15, .addLoad, first(2))
        #expect(WorkoutSummaryText.target(second)?.detail == "on sets 1 and 2")
        #expect(WorkoutSummaryText.change(second) == .up("5 lb"))
        #expect(WorkoutSummaryText.goal(second)?.text == "Set 3 moves up once sets 1 and 2 reach 8 reps.")
        let every = raises([(20, 9), (20, 8), (15, 15)], next: 20, .addLoad)
        #expect(WorkoutSummaryText.change(every) == .up("5 lb"))
        #expect(WorkoutSummaryText.why(every) == "From the rule.")
    }

    @Test("set 1 holds a weight the rest come down from: 5 lb down")
    func restComeDown() {
        let next = raises([(20, 7), (20, 4), (20, 4)], next: 15, .drop, first(1))
        #expect(WorkoutSummaryText.change(next) == .down("5 lb"))
    }

    @Test("reps climb one set at a time: the rule's line, and the top of the range adds weight")
    func oneMore() {
        let inside = raises([(15, 11), (15, 10), (15, 10)], next: 15, .addReps, Climb(oneMore: 1))
        #expect(WorkoutSummaryText.why(inside) == "From the rule.")
        #expect(WorkoutSummaryText.goal(inside)?.text == "All 3 sets at 12 reps, RPE 8 or easier.")
        let top = raises([(15, 12), (15, 12), (15, 12)], next: 15, .addReps, Climb(oneMore: 0))
        #expect(WorkoutSummaryText.goal(top) == nil)
    }
}
