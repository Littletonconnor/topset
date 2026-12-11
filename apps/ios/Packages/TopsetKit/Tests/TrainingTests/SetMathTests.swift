import Testing

@testable import Training

@Suite("Set math")
struct SetMathTests {
    let barbell = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
    let lunge = ExerciseTraits(tracking: .weightReps, loadingType: .dumbbell, laterality: .unilateral)

    @Test("tonnage is load × reps, and warm-ups count nothing")
    func tonnage() {
        #expect(SetMath.tonnage(SetInput(type: .working, loadLb: 185, reps: 8, rpe: 8), barbell) == 1480)
        #expect(SetMath.tonnage(SetInput(type: .warmup, loadLb: 135, reps: 5, rpe: nil), barbell) == 0)
    }

    @Test("a unilateral set logged once counts both sides")
    func unilateral() {
        #expect(SetMath.tonnage(SetInput(type: .working, loadLb: 40, reps: 10, rpe: nil), lunge) == 800)
    }

    @Test("the top set is the heaviest, then the most reps")
    func topSet() {
        let sets = [
            SetInput(type: .warmup, loadLb: 225, reps: 1, rpe: nil),
            SetInput(type: .working, loadLb: 185, reps: 6, rpe: 9),
            SetInput(type: .working, loadLb: 185, reps: 8, rpe: 8),
        ]
        let top = SetMath.topSet(sets, barbell)
        #expect(top?.setIndex == 2)
        #expect(top?.loadLb == 185)
    }
}

@Suite("Hard sets")
struct HardSetTests {
    @Test("each row's hard-set credit matches the TypeScript fixture")
    func fixtureCases() throws {
        let doc = try rawFixture("hard-sets")
        #expect(!doc["cases"].items.isEmpty)
        for testCase in doc["cases"].items {
            let set: SetInput = try testCase["set"].decode()
            try expectMatch(SetMath.hardSetCredit(set), testCase["expected"], testCase["name"].text)
        }
    }
}
