import Testing

@testable import Training

@Suite("Block goals and check-in highlights")
struct BlockGoalsTests {
    struct Case<Input: Decodable & Sendable, Expected: Decodable & Sendable>: Decodable, Sendable,
        CustomTestStringConvertible
    {
        let name: String
        let input: Input
        let expected: Expected

        var testDescription: String { name }
    }

    struct Goals: Decodable, Sendable {
        let suggest: [Case<BlockGoals.SuggestInput, GoalSet>]
        let choices: [Case<BlockGoals.SuggestInput, BlockGoals.Choices>]
        let progress: [Case<BlockGoals.ProgressInput, BlockGoalProgress>]
    }

    struct CheckIns: Decodable, Sendable {
        let checkIn: [Case<CheckInInput, CheckInHighlights>]
    }

    static let goals = try? loadFixture("block-goals", as: Goals.self).get()
    static let checkIns = try? loadFixture("check-in", as: CheckIns.self).get()

    @Test("both fixture files load")
    func fixturesLoad() throws {
        #expect(try loadFixture("block-goals", as: Goals.self).get().progress.count > 5)
        #expect(try loadFixture("check-in", as: CheckIns.self).get().checkIn.count > 5)
    }

    @Test("suggest matches block-goals.json", arguments: goals?.suggest ?? [])
    func suggest(_ testCase: Case<BlockGoals.SuggestInput, GoalSet>) {
        let goal = BlockGoals.suggest(testCase.input)
        #expect(goal == testCase.expected)
    }

    @Test("choices match block-goals.json", arguments: goals?.choices ?? [])
    func choices(_ testCase: Case<BlockGoals.SuggestInput, BlockGoals.Choices>) {
        #expect(BlockGoals.choices(testCase.input) == testCase.expected)
    }

    @Test("progress matches block-goals.json", arguments: goals?.progress ?? [])
    func progress(_ testCase: Case<BlockGoals.ProgressInput, BlockGoalProgress>) {
        #expect(BlockGoals.progress(testCase.input) == testCase.expected)
    }

    @Test("highlights match check-in.json", arguments: checkIns?.checkIn ?? [])
    func highlights(_ testCase: Case<CheckInInput, CheckInHighlights>) {
        #expect(CheckInHighlights.of(testCase.input) == testCase.expected)
    }
}
