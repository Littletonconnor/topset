import Foundation
import Store
import Testing
import Training

@testable import Logging

@Suite("Attempts on max day")
struct AttemptSetsTests {
    private func set(_ loadLb: Double, rpe: Double?, isLogged: Bool = true) -> WorkoutSet {
        let set = WorkoutSet(position: 1, row: .init(type: .working, loadLb: loadLb, reps: 1))
        set.rpe = rpe
        set.completedAt = isLogged ? .now : nil
        return set
    }

    @Test("a miss sits after the lighter one made and before the same weight made")
    func order() {
        let done = AttemptSets.done(
            [set(230, rpe: 8), set(245, rpe: 10), set(255, rpe: nil, isLogged: false)], missed: [245])
        #expect(done.map(\.loadLb) == [230, 245, 245])
        #expect(done.map(\.isMade) == [true, false, true])
    }

    @Test("a bench max asks for a spotter first, and a miss says the last one made counts")
    func advice() {
        let bench = MaxDayRun.Lift(kind: .bench, exerciseID: "barbell-bench-press", maxLb: 245)
        let squat = MaxDayRun.Lift(kind: .squat, exerciseID: "back-squat", maxLb: 315)
        #expect(AttemptSets.advice(bench, done: []) == "Have a spotter, or set the safety bars first.")
        #expect(AttemptSets.advice(squat, done: []) == nil)
        let made = AttemptSets.Done(loadLb: 230, isMade: true, rpe: 8, setID: "a")
        let missed = AttemptSets.Done(loadLb: 245, isMade: false, rpe: nil, setID: nil)
        #expect(AttemptSets.advice(bench, done: [made]) == nil)
        #expect(AttemptSets.advice(bench, done: [made, missed])?.hasSuffix("Or stop here: 230 counts.") == true)
    }
}
