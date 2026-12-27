import Testing

@testable import Training

@Suite("Starting plan")
struct StartingPlanTests {
    @Test("strength sits lower than muscle on compounds")
    func strengthIsHeavier() {
        let strength = StartingPlan.reps(goal: .strength, experience: .intermediate, mechanic: .compound)
        let muscle = StartingPlan.reps(goal: .muscle, experience: .intermediate, mechanic: .compound)
        #expect(strength.max < muscle.max)
    }

    @Test("new lifters start two reps higher on compounds only")
    func newLifters() {
        let new = StartingPlan.reps(goal: .strength, experience: .new, mechanic: .compound)
        #expect(new == Bounds(min: 6, max: 8))
        let isolation = StartingPlan.reps(goal: .muscle, experience: .new, mechanic: .isolation)
        #expect(isolation == Bounds(min: 10, max: 15))
    }

    @Test("a known load becomes the target; otherwise RPE leads")
    func target() {
        let known = StartingPlan.prescription(goal: .muscle, experience: .advanced, mechanic: .compound, loadLb: 185)
        #expect(known.target == .load(lb: 185))
        let unknown = StartingPlan.prescription(goal: .muscle, experience: .advanced, mechanic: .compound, loadLb: nil)
        #expect(unknown.target == .rpe)
    }

    @Test("sets and reps read 3 × 6–8")
    func display() {
        #expect(StartingPlan.display(sets: 3, reps: Bounds(min: 6, max: 8)) == "3 × 6–8")
        #expect(StartingPlan.display(sets: 5, reps: Bounds(min: 5, max: 5)) == "5 × 5")
        #expect(StartingPlan.display(sets: 1, reps: nil) == "1 set")
    }
}
