import Testing

@testable import Home

@MainActor
@Suite("Choose lifts")
struct ChooseLiftsListTests {
    @Test("a tap adds a lift at the end or takes it out")
    func toggle() {
        #expect(ChooseLiftsList.toggle("deadlift", in: ["back-squat"]) == ["back-squat", "deadlift"])
        #expect(ChooseLiftsList.toggle("back-squat", in: ["back-squat", "deadlift"]) == ["deadlift"])
    }

    @Test("up to three, and the card always keeps one")
    func limits() {
        let full = ["back-squat", "deadlift", "barbell-bench-press"]
        #expect(ChooseLiftsList.toggle("overhead-press", in: full) == full)
        #expect(!ChooseLiftsList.canToggle("overhead-press", in: full))
        #expect(ChooseLiftsList.toggle("back-squat", in: ["back-squat"]) == ["back-squat"])
        #expect(!ChooseLiftsList.canToggle("back-squat", in: ["back-squat"]))
    }
}
