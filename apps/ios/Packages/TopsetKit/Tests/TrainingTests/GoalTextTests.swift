import Testing

@testable import Training

@Suite("Goal text")
struct GoalTextTests {
    @Test("every goal has a title and a line of detail")
    func goals() {
        for goal in Goal.allCases {
            #expect(!goal.title.isEmpty)
            #expect(!goal.detail.isEmpty)
        }
        #expect(Goal.general.title == "General fitness")
    }

    @Test("experience reads as time spent lifting")
    func experience() {
        #expect(Experience.allCases.map(\.title) == ["Under a year", "1–3 years", "3+ years"])
    }
}
