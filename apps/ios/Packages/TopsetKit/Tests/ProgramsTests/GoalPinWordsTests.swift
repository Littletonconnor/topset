import DesignSystem
import Testing

@testable import Programs
@testable import Store
@testable import Training

@MainActor
@Suite("Goals as pins")
struct GoalPinWordsTests {
    private func goal(_ status: GoalStatus, toGo: Double = 0, share: Double = 1) -> BlockGoalProgress {
        BlockGoalProgress(
            status: status, now: GoalSet(loadLb: 195, reps: 5), toGoLb: toGo, share: share, weeksBehind: 0,
            projected: nil)
    }

    @Test("a goal at the end is hit, or this much short")
    func outcome() {
        #expect(GoalPinWords.outcome(goal(.reached)) == "Hit")
        #expect(GoalPinWords.outcome(goal(.behind, toGo: 5)) == "\(loadLabel(5)) short")
    }

    @Test("on pace says what is left, behind says so")
    func note() {
        #expect(GoalPinWords.note(goal(.onPace, toGo: 10)) == "\(loadLabel(10)) to go")
        #expect(GoalPinWords.note(goal(.flat, toGo: 10)) == "Behind")
        #expect(GoalPinWords.note(goal(.reached)) == "Hit")
    }

    @Test("the gold is the week's share of the way to the goal, and any gain shows")
    func added() {
        let gain = WeekGainsTests.lift("back-squat", from: (250, 5), to: (255, 5))
        // 10 lb left at half way is a climb of 20 lb, and 5 of them went on this week.
        #expect(GoalPinWords.added(gain, to: goal(.onPace, toGo: 10, share: 0.5)) == 0.25)
        let rep = WeekGainsTests.lift("back-squat", from: (255, 4), to: (255, 5))
        #expect(GoalPinWords.added(rep, to: goal(.onPace, toGo: 10, share: 0.5)) > 0)
        #expect(GoalPinWords.added(gain, to: goal(.reached)) > 0)
    }

    @Test("a lift with nothing to judge it by has no pin")
    func waiting() {
        let line = WeeklyCheckIn.GoalLine(
            goalID: "g", exerciseID: "back-squat", name: "Back Squat", goal: GoalSet(loadLb: 265, reps: 5),
            progress: nil, next: nil, hitOn: nil)
        #expect(GoalPinWords.pins([line], gains: []).isEmpty)
    }
}
