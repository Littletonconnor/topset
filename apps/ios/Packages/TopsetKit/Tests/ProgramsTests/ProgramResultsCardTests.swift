import Testing

@testable import Programs
@testable import Store
@testable import Training

@MainActor
@Suite("What a program came to")
struct ProgramResultsCardTests {
    private func result(_ name: String, from start: Double, to now: Double) -> WeeklyCheckIn.LiftResult {
        WeeklyCheckIn.LiftResult(
            exerciseID: name, name: name, start: GoalSet(loadLb: start, reps: 5), now: GoalSet(loadLb: now, reps: 5))
    }

    private func goal(_ status: GoalStatus, short: Double = 0) -> BlockGoalProgress {
        BlockGoalProgress(
            status: status, now: GoalSet(loadLb: 195, reps: 5), toGoLb: short, share: 1, weeksBehind: 0,
            projected: nil)
    }

    @Test("the results lead with goals hit, then lifts up, and only lifts when none has a goal")
    func headline() {
        let plain = result("Row", from: 135, to: 150)
        var squat = result("Squat", from: 240, to: 265)
        #expect(ProgramResultsCard.headline([squat, plain]) == "Both lifts up")
        squat.goal = goal(.reached)
        var press = result("Press", from: 110, to: 110)
        press.goal = goal(.flat, short: 10)
        #expect(ProgramResultsCard.headline([squat, plain, press]) == "1 of 2 goals hit, 2 of 3 lifts up")
        #expect(ProgramResultsCard.headline([squat, plain, plain]) == "1 of 1 goals hit, all 3 lifts up")
        #expect(ProgramResultsCard.headline([result("Press", from: 110, to: 115)]) == "1 of 1 lifts up")
    }

    @Test("each lift goes from its set at the start to now, and says how far short its goal is")
    func lift() {
        #expect(ProgramResultsCard.change(result("Squat", from: 240, to: 265)) == "240 → 265 × 5")
        #expect(ProgramResultsCard.outcome(goal(.reached)) == "Goal hit")
        #expect(ProgramResultsCard.outcome(goal(.behind, short: 5)) == "\(loadLabel(5)) short of its goal")
    }
}
