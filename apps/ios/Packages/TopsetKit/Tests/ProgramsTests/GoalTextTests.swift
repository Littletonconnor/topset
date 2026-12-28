import Testing
import Training

@testable import Programs
@testable import Store

@MainActor
@Suite("Goals in words")
struct GoalTextTests {
    @Test("every goal reads as on pace, behind or hit, and nothing else")
    func statuses() {
        #expect(GoalText.status(.ahead) == GoalText.status(.onPace))
        #expect(GoalText.status(.flat) == GoalText.status(.behind))
        #expect(GoalText.status(.reached) == "Hit")
    }

    @Test("the program's row counts them once a week is finished")
    func counted() {
        let goals = [GoalStatus.reached, .onPace, .ahead, .flat].map { GoalsScreenTests.goal($0) }
        #expect(GoalText.summary(GoalsScreenTests.goals(goals, weeksDone: 3)) == "1 hit, 2 on pace, 1 behind")
        #expect(GoalText.summary(GoalsScreenTests.goals([goals[1]], weeksDone: 1)) == "1 on pace")
    }

    @Test("in the first week the row names a goal, and before any sets says when they come")
    func firstWeek() {
        let goal = GoalsScreenTests.goal()
        let set = CheckInText.set(GoalSet(loadLb: 265, reps: 5))
        #expect(GoalText.summary(GoalsScreenTests.goals([goal])) == "Back Squat \(set)")
        #expect(GoalText.summary(GoalsScreenTests.goals([goal, goal, goal])) == "Back Squat \(set), and 2 more")
        let waiting = GoalsScreenTests.goal(isSet: false, offer: nil)
        #expect(GoalText.summary(GoalsScreenTests.goals([waiting])) == "Set after your first workout")
    }
}
