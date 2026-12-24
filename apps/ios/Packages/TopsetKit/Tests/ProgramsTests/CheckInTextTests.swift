import Testing
import Training

@testable import Programs

@Suite("A week's suggestion")
struct CheckInTextTests {
    /// The one highlight a week with this input finds.
    private func highlight(_ edit: (inout CheckInInput) -> Void) throws -> CheckInHighlight {
        var input = CheckInInput()
        edit(&input)
        return try #require(CheckInHighlights.of(input).all.first)
    }

    @Test("a held muscle asks for the sets that stay inside its range")
    func muscle() throws {
        let add = try highlight { $0.muscles = [.init(group: .chest, sets: 12, answer: .add)] }
        #expect(CheckInText.setChange(add) == 2)
        #expect(CheckInText.suggestion(add).title == "Add 2 sets for chest")
        #expect(CheckInText.suggestion(add).button == "Add 2 sets")
        let nearTop = try highlight { $0.muscles = [.init(group: .chest, sets: 19, answer: .add)] }
        #expect(CheckInText.suggestion(nearTop).button == "Add 1 set")
        let drop = try highlight { $0.muscles = [.init(group: .chest, sets: 16, answer: .remove)] }
        #expect(CheckInText.setChange(drop) == -2)
        #expect(CheckInText.suggestion(drop).title == "Drop 2 sets for chest")
    }

    @Test("a goal running behind says by how much and where the lift is heading")
    func goal() throws {
        let behind = try highlight {
            $0.goals = [
                .init(
                    exerciseId: "overhead-press", goal: GoalSet(loadLb: 125, reps: 6), status: .behind, weeksBehind: 2,
                    behindCheckIns: 2, projected: nil)
            ]
        }
        let ends = GoalSet(loadLb: 120, reps: 6)
        let text = CheckInText.suggestion(behind, projected: ends)
        #expect(text.detail.hasPrefix("It is 2 weeks behind \(CheckInText.set(GoalSet(loadLb: 125, reps: 6)))."))
        #expect(text.detail.hasSuffix("it ends near \(CheckInText.set(ends))."))
    }
}
