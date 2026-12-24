import Testing

@testable import Training

@Suite("Personal best")
struct PersonalBestTests {
    let bench = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
    let sets = [SetInput(type: .working, loadLb: 185, reps: 8, rpe: 8)]

    @Test("beating the old e1RM is a best, from the set that did it")
    func newBest() {
        let best = PersonalBest.find(sets: sets, traits: bench, previousBestLb: 240)
        #expect(best == PersonalBest(e1rmLb: 247, set: sets[0]))
        #expect(PersonalBest.setText(sets[0]) == "185 × 8 @ 8")
    }

    @Test("matching it, or a first time, is not")
    func notABest() {
        #expect(PersonalBest.find(sets: sets, traits: bench, previousBestLb: 247) == nil)
        #expect(PersonalBest.find(sets: sets, traits: bench, previousBestLb: nil) == nil)
    }
}
