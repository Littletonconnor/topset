import Testing

@testable import Training

@Suite("Load mode")
struct LoadModeTests {
    let pullUp = ExerciseTraits(tracking: .reps, loadingType: .bodyweight, laterality: .bilateral)
    let weightedPullUp = ExerciseTraits(tracking: .weightReps, loadingType: .bodyweight, laterality: .bilateral)

    @Test("push-ups and pull-ups log reps alone until weight is added")
    func repsOnly() {
        #expect(LoadMode.of(pullUp, chosen: nil, loaded: false, isNew: true) == .repsOnly)
        #expect(LoadMode.of(pullUp, chosen: nil, loaded: true, isNew: false) == .added)
        #expect(LoadMode.of(pullUp, chosen: .added, loaded: false, isNew: false) == .added)
        #expect(LoadMode.of(pullUp, chosen: .repsOnly, loaded: true, isNew: false) == .repsOnly)
    }

    @Test("a weighted pull-up starts weighted and can go bodyweight only")
    func weighted() {
        #expect(LoadMode.of(weightedPullUp, chosen: nil, loaded: false, isNew: true) == .added)
        #expect(LoadMode.of(weightedPullUp, chosen: nil, loaded: false, isNew: false) == .repsOnly)
        #expect(LoadMode.of(weightedPullUp, chosen: nil, loaded: true, isNew: false) == .added)
        #expect(LoadMode.of(weightedPullUp, chosen: .repsOnly, loaded: true, isNew: true) == .repsOnly)
    }

    @Test("loaded lifts always log the weight; timed lifts never do")
    func loadedLifts() {
        let bench = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
        let assisted = ExerciseTraits(tracking: .assistedReps, loadingType: .machine, laterality: .bilateral)
        let plank = ExerciseTraits(tracking: .time, loadingType: .time, laterality: .bilateral)
        #expect(LoadMode.of(bench, chosen: .repsOnly, loaded: false, isNew: true) == .weight)
        #expect(LoadMode.of(assisted, chosen: nil, loaded: false, isNew: true) == .weight)
        #expect(LoadMode.of(plank, chosen: .added, loaded: true, isNew: true) == .repsOnly)
        let rower = ExerciseTraits(tracking: .distanceTime, loadingType: .time, laterality: .bilateral)
        let carry = ExerciseTraits(tracking: .weightDistance, loadingType: .dumbbell, laterality: .bilateral)
        #expect(LoadMode.of(rower, chosen: nil, loaded: false, isNew: true) == .repsOnly)
        #expect(LoadMode.of(carry, chosen: nil, loaded: false, isNew: true) == .weight)
    }

    @Test("only bodyweight lifts counted in reps can switch")
    func switching() {
        #expect(LoadMode.canSwitch(pullUp))
        #expect(LoadMode.canSwitch(weightedPullUp))
        #expect(
            !LoadMode.canSwitch(ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)))
    }
}
