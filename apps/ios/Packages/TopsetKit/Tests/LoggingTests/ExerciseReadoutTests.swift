import Testing
import Training

@testable import Logging

@Suite("Exercise readout")
struct ExerciseReadoutTests {
    private func set(_ load: Double?, _ reps: Int?, rpe: Double? = nil, warmup: Bool = false) -> SetInput {
        SetInput(type: warmup ? .warmup : .working, loadLb: load, reps: reps, rpe: rpe)
    }

    @Test("a set reads load × reps, reps alone without a weight, seconds when timed")
    func setText() {
        #expect(ExerciseReadout.set(loadLb: 235, reps: 6) == "235 × 6")
        #expect(ExerciseReadout.set(loadLb: nil, reps: 12) == "12 reps")
        #expect(ExerciseReadout.set(loadLb: nil, reps: 45, timed: true) == "45 s")
    }

    @Test("the target names the rep range and the RPE")
    func target() {
        let reps = Bounds(min: 4, max: 6)
        #expect(ExerciseReadout.target(reps: reps, rpe: Bounds(min: 8, max: 8)) == "Target 4–6 reps @ 8")
        #expect(ExerciseReadout.target(reps: reps, rpe: Bounds(min: 7, max: 8)) == "Target 4–6 reps @ 7–8")
        #expect(ExerciseReadout.target(reps: Bounds(min: 1, max: 1), rpe: nil) == "Target 1 rep")
        #expect(ExerciseReadout.target(reps: nil, rpe: nil) == nil)
    }

    @Test("an RPE-only set says how many reps to leave")
    func effortHint() {
        let range = ExerciseReadout.effortHint(rpe: Bounds(min: 7, max: 8))
        #expect(range == "Pick a weight that leaves 2–3 reps in the tank")
        let one = ExerciseReadout.effortHint(rpe: Bounds(min: 9, max: 9))
        #expect(one == "Pick a weight that leaves 1 rep in the tank")
        #expect(ExerciseReadout.effortHint(rpe: Bounds(min: 10, max: 10)) == "Go until you can't do another rep")
    }

    @Test("last time names the weight once while it holds, skipping warm-ups")
    func line() {
        let held = [set(135, 5, warmup: true), set(230, 6), set(230, 6), set(230, 5), set(230, 5)]
        #expect(ExerciseReadout.line(held) == "230 × 6 · 6 · 5 · 5")
        #expect(ExerciseReadout.line([set(230, 6), set(225, 5)]) == "230 × 6 · 225 × 5")
        #expect(ExerciseReadout.line([set(135, 5, warmup: true)]) == nil)
    }

    @Test("each set lines up with the same working set last time")
    func last() {
        let sets = [set(135, 5, warmup: true), set(230, 6), set(225, 5)]
        #expect(ExerciseReadout.last(0, of: sets) == "230 × 6")
        #expect(ExerciseReadout.last(1, of: sets) == "225 × 5")
        #expect(ExerciseReadout.last(2, of: sets) == nil)
    }

    @Test("the top set is the heaviest, then the most reps")
    func top() {
        let top = ExerciseReadout.top([set(230, 6), set(240, 3), set(240, 4), set(300, 5, warmup: true)])
        #expect(top?.loadLb == 240)
        #expect(top?.reps == 4)
    }

    @Test("a warm-up's card says Warm-up, not Set 1")
    func cardLabel() {
        #expect(ExerciseReadout.cardLabel(index: 1, of: 4) == "Set 2 of 4")
        #expect(ExerciseReadout.cardLabel(index: nil, of: 4) == "Warm-up")
    }

    @Test("effort spans the rated sets")
    func effort() {
        #expect(ExerciseReadout.effort([set(230, 6, rpe: 8), set(230, 5, rpe: 9)]) == "RPE 8–9")
        #expect(ExerciseReadout.effort([set(230, 6, rpe: 8.5)]) == "RPE 9")
        #expect(ExerciseReadout.effort([set(230, 6)]) == nil)
    }
}
