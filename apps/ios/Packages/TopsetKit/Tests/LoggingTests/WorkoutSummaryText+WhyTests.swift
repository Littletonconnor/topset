import Store
import Testing
import Training

@testable import Logging

@Suite("Workout complete: why and what adds weight")
struct WorkoutSummaryWhyTests {
    func lift(
        _ decision: NextTargetResult.Decision, reps: [Int], load: Double? = 100, at today: Double = 100
    ) -> WorkoutResult.NextTime {
        WorkoutResult.NextTime(
            exerciseID: "barbell-row", name: "Barbell Row", loadLb: load, reps: Bounds(min: 8, max: 10),
            because: "From the rule.", decision: decision,
            sets: [SetInput(type: .warmup, loadLb: 45, reps: 10, rpe: nil)]
                + reps.map { SetInput(type: .working, loadLb: today, reps: $0, rpe: 8) },
            plannedSets: reps.count, rpe: Bounds(min: 7, max: 8))
    }

    func because(_ text: String, _ next: WorkoutResult.NextTime) -> WorkoutResult.NextTime {
        var next = next
        next.because = text
        return next
    }

    @Test("sets under the range say so and name the sets that add weight")
    func under() {
        let row = lift(.hold, reps: [7, 7, 7])
        #expect(WorkoutSummaryText.why(row) == "All 3 sets at 7, under the 8–10 range.")
        let goal = WorkoutSummaryText.Goal(label: "To add weight", text: "All 3 sets at 10 reps, RPE 8 or easier.")
        #expect(WorkoutSummaryText.goal(row) == goal)
        #expect(WorkoutSummaryText.change(row) == .same)
        let mixed = lift(.hold, reps: [9, 8, 7])
        #expect(WorkoutSummaryText.why(mixed) == "9, 8, 7: 1 of 3 sets under the 8–10 range.")
    }

    @Test("a skipped set is why the weight holds, and the goal counts every planned set")
    func short() {
        var bench = lift(.hold, reps: [6, 6, 5], load: 210, at: 210)
        bench.reps = Bounds(min: 4, max: 6)
        bench.plannedSets = 4
        #expect(WorkoutSummaryText.why(bench) == "3 of 4 sets done.")
        #expect(WorkoutSummaryText.goal(bench)?.text == "All 4 sets at 6 reps, RPE 8 or easier.")
    }

    @Test("sets inside the range aim for the top")
    func inside() {
        let pair = lift(.addReps, reps: [9, 9])
        #expect(WorkoutSummaryText.why(pair) == "Both sets at 9, inside 8–10.")
        #expect(WorkoutSummaryText.goal(pair)?.text == "Both sets at 10 reps, RPE 8 or easier.")
    }

    @Test("reps at the top but too hard ask for the same reps at the planned effort")
    func heavy() {
        let hard = because("Hit 10, 10, 10 at RPE 9. Same 100 lb until it's RPE 8.", lift(.hold, reps: [10, 10, 10]))
        #expect(WorkoutSummaryText.why(hard) == "Hit 10, 10, 10 at RPE 9. Same 100 lb until it's RPE 8.")
        #expect(WorkoutSummaryText.goal(hard)?.text == "The same reps at RPE 8 or easier.")
    }

    @Test("a rise says the top was reached, shows the step up, then the reps to rebuild")
    func rise() {
        let up = lift(.addLoad, reps: [10, 10, 10], load: 105)
        #expect(WorkoutSummaryText.why(up) == "All 3 sets at 10, the top of 8–10, at RPE 8 or easier.")
        #expect(WorkoutSummaryText.change(up) == .up("5 lb"))
        #expect(WorkoutSummaryText.goal(up) == .init(label: "Then", text: "Build back up to 10 reps on every set."))
    }

    @Test("a rise or drop the plan can't explain keeps the rule's own reason")
    func ruleReason() {
        let easier = because("Easier than planned. Trying 110 lb.", lift(.addLoad, reps: [9, 9, 9], load: 110))
        #expect(WorkoutSummaryText.why(easier) == "Easier than planned. Trying 110 lb.")
        let drop = because("Under 8 reps twice at 100 lb. Dropping to 90 lb.", lift(.drop, reps: [6, 6, 6], load: 90))
        #expect(WorkoutSummaryText.why(drop) == "Under 8 reps twice at 100 lb. Dropping to 90 lb.")
        #expect(WorkoutSummaryText.change(drop) == .down("10 lb"))
        #expect(WorkoutSummaryText.goal(drop)?.label == "Then")
    }

    @Test("a lift with no weight has no change and no weight goal")
    func noWeight() {
        let pullUp = lift(.addReps, reps: [9, 8, 7], load: nil, at: 0)
        #expect(WorkoutSummaryText.change(pullUp) == nil)
        #expect(WorkoutSummaryText.goal(pullUp) == nil)
    }

    @Test("only a lift still learning its weight gets a line, and it says what that means")
    func calibration() {
        let finding = WorkoutSummaryText.calibrationLine(.finding)
        #expect(finding?.hasPrefix("Finding its weight. It moves in bigger steps") == true)
        #expect(WorkoutSummaryText.calibrationLine(.settling)?.hasPrefix("Settling in.") == true)
        #expect(WorkoutSummaryText.calibrationLine(.calibrated) == nil)
    }
}

extension WorkoutSummaryWhyTests {
    @Test("a new lifter's barbell lift adds weight at the bottom of its range")
    func linear() {
        var row = lift(.hold, reps: [8, 7, 7])
        row.linear = true
        #expect(WorkoutSummaryText.goal(row)?.text == "All 3 sets at 8 reps, RPE 8 or easier.")
        var up = lift(.addLoad, reps: [8, 8, 8], load: 105)
        up.linear = true
        #expect(WorkoutSummaryText.goal(up)?.text == "8 reps on every set adds weight again.")
    }

    @Test("a lifter who counts reps left reads why and the goal in reps left")
    func repsLeft() {
        let row = lift(.hold, reps: [7, 7, 7])
        #expect(WorkoutSummaryText.goal(row, effort: .repsLeft)?.text == "All 3 sets at 10 reps, 2 or more left.")
        let hard = because("Hit 10, 10, 10 at RPE 9. Same 100 lb until it's RPE 8.", lift(.hold, reps: [10, 10, 10]))
        #expect(
            WorkoutSummaryText.why(hard, effort: .repsLeft)
                == "Hit 10, 10, 10 with 1 left. Same 100 lb until it's 2 left.")
        #expect(WorkoutSummaryText.goal(hard, effort: .repsLeft)?.text == "The same reps with 2 or more left.")
    }
}
