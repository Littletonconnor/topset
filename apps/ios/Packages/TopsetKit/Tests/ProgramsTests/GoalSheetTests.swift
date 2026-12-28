import Testing
import Training

@testable import Programs
@testable import Store

@MainActor
@Suite("Goal sheet")
struct GoalSheetTests {
    @Test("easy, challenging and stretch each say what they add a week")
    func choices() {
        let choices = GoalSheet.choices(GoalsScreenTests.offer)
        #expect(choices.map(\.title) == ["Easy", "Challenging", "Stretch"])
        #expect(choices.map(\.goal.loadLb) == [255, 265, 275])
        #expect(choices.map(\.detail) == ["Add 3 lb a week", "Add 5 lb a week, your usual", "Add 7 lb a week"])
    }

    @Test("a climb under a pound a week is one jump, and only a real pace is called usual")
    func smallClimb() {
        let offer = ProgramGoal.Offer(
            start: GoalSet(loadLb: 245, reps: 5),
            choices: BlockGoals.choices(.init(startMaxLb: 290, lbPerWeek: nil, weeks: 8, reps: 5, stepLb: 5)), weeks: 8,
            isOwnPace: false)
        let choices = GoalSheet.choices(offer)
        #expect(choices.map(\.title) == ["Challenging", "Stretch"])
        #expect(choices.first?.detail == "Add 5 lb by then")
    }

    @Test("the footer says where the climb starts and when it is due")
    func footer() {
        let start = CheckInText.set(GoalSet(loadLb: 240, reps: 5))
        #expect(
            GoalSheet.footer(GoalsScreenTests.offer, by: GoalsScreenTests.by)
                == "By \(GoalText.day(GoalsScreenTests.by)), starting from \(start).")
    }
}
