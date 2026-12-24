import Contracts
import Foundation
import Testing
import Training

@testable import Store

@Suite("The coach's words")
struct CoachTextTests {
    private func answer(_ kind: CoachAnswer.Kind, _ fill: (inout CoachAnswer) -> Void = { _ in }) -> CoachAnswer {
        var answer = CoachAnswer(kind: kind, key: kind.rawValue)
        answer.exerciseId = "barbell-bench-press"
        answer.group = .chest
        answer.weeks = 3
        answer.set = GoalSet(loadLb: 195, reps: 6)
        fill(&answer)
        return answer
    }

    @Test("each answer names its one problem")
    func titles() {
        #expect(CoachText.title(answer(.moreSets)) == "Your chest needs more sets")
        #expect(CoachText.title(answer(.moreSets) { $0.group = .quads }) == "Your quads need more sets")
        #expect(CoachText.title(answer(.missed) { $0.muscle = .sideDelts }) == "Nothing trains your side delts")
        #expect(CoachText.title(answer(.newLift)) == "Time to swap Barbell Bench Press")
        #expect(CoachText.subject(answer(.moreSets)) == "Your chest")
    }

    @Test("Today's row gives the first fact")
    func details() {
        #expect(CoachText.detail(answer(.moreSets)) == "Barbell Bench Press stuck 3 weeks")
        #expect(CoachText.detail(answer(.limit) { $0.area = "Left shoulder" }) == "Your limit: Left shoulder")
    }

    @Test("the lead shows the set that hasn't been beaten")
    func lead() {
        #expect(CoachText.lead(answer(.moreSets)) == "Barbell Bench Press hasn’t beaten 195 × 6 in 3 weeks.")
        #expect(CoachText.set(GoalSet(loadLb: 0, reps: 12)) == "× 12")
    }

    @Test("a tired lifter reads their own effort scale")
    func harder() {
        #expect(CoachText.harder(by: 1, effort: .rpe).contains("1 RPE harder"))
        #expect(!CoachText.harder(by: 1, effort: .repsLeft).contains("RPE"))
    }
}
