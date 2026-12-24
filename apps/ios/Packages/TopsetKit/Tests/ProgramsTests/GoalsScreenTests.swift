import Testing
import Training

@testable import Programs
@testable import Store

@MainActor
@Suite("Goals screen")
struct GoalsScreenTests {
    private func suggestion(start: GoalSet?, current: GoalSet? = nil) -> GoalSuggestion {
        GoalSuggestion(
            exerciseID: "back-squat", name: "Back Squat", start: start, suggested: GoalSet(loadLb: 300, reps: 4),
            weeks: 7, stepLb: 5, current: current)
    }

    @Test("a lift shows its goal, else the suggestion, and Set when there is nothing to suggest from")
    func value() {
        let start = GoalSet(loadLb: 280, reps: 4)
        #expect(GoalsScreen.value(suggestion(start: start)) == CheckInText.set(GoalSet(loadLb: 300, reps: 4)))
        #expect(GoalsScreen.value(suggestion(start: start, current: start)) == CheckInText.set(start))
        #expect(GoalsScreen.value(suggestion(start: nil)) == "Set")
    }

    @Test("where the lift was when the program started reads as a sentence")
    func atStart() {
        let start = GoalSet(loadLb: 280, reps: 4)
        #expect(GoalsScreen.atStart(start) == "You could do about \(CheckInText.set(start)) when this started")
    }
}
