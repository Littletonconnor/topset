import Testing

@testable import Programs
@testable import Store
@testable import Training

@MainActor
@Suite("What got better")
struct WeekGainsTests {
    private func goal(_ status: GoalStatus, short: Double = 0) -> BlockGoalProgress {
        BlockGoalProgress(
            status: status, now: GoalSet(loadLb: 195, reps: 5), toGoLb: short, share: 1, weeksBehind: 0,
            projected: nil)
    }

    @Test("a lift says what it was, and a lift with no weight on it only its reps")
    func was() {
        let squat = WeeklyCheckIn.LiftResult(
            exerciseID: "back-squat", name: "Back Squat", start: GoalSet(loadLb: 250, reps: 5),
            now: GoalSet(loadLb: 255, reps: 5))
        #expect(LiftResultRow.was(squat) == "Was 250 × 5")
        let pullUp = WeeklyCheckIn.LiftResult(
            exerciseID: "pull-up", name: "Pull-Up", start: GoalSet(loadLb: 0, reps: 8),
            now: GoalSet(loadLb: 0, reps: 10))
        #expect(LiftResultRow.was(pullUp) == "Was × 8")
    }

    @Test("a goal at the end is hit, or this much short")
    func outcome() {
        #expect(ProgramResults.outcome(goal(.reached)) == "Hit")
        #expect(ProgramResults.outcome(goal(.behind, short: 5)) == "\(loadLabel(5)) short")
    }
}
