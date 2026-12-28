import Store
import SwiftData
import Testing
import Training

@testable import Logging

@Suite("Exercise readout")
struct ExerciseReadoutTests {
    private func set(_ load: Double?, _ reps: Int?, rpe: Double? = nil, warmup: Bool = false) -> SetInput {
        SetInput(type: warmup ? .warmup : .working, loadLb: load, reps: reps, rpe: rpe)
    }

    @Test("a set reads load × reps, reps alone without a weight")
    func setText() {
        #expect(ExerciseReadout.set(loadLb: 235, reps: 6) == "235 × 6")
        #expect(ExerciseReadout.set(loadLb: nil, reps: 12) == "12 reps")
    }

    @Test("last time for holds, carries and cardio reads in their own columns")
    func measuredLine() {
        let plank = SetColumns(tracking: .time, loadMode: .repsOnly)
        let holds = [
            SetInput(type: .working, loadLb: nil, reps: nil, rpe: nil, durationS: 45),
            SetInput(type: .working, loadLb: nil, reps: 40, rpe: nil),
        ]
        #expect(ExerciseReadout.line(holds, columns: plank) == "0:45 · 0:40")
        let rower = SetColumns(tracking: .distanceTime, loadMode: .repsOnly, scale: .metres)
        let piece = [SetInput(type: .working, loadLb: nil, reps: nil, rpe: nil, durationS: 118, distanceM: 500)]
        #expect(ExerciseReadout.line(piece, columns: rower) == "500 m in 1:58 · 1:58 /500 m")
        let bench = SetColumns(tracking: .weightReps, loadMode: .weight)
        #expect(ExerciseReadout.line([set(230, 6), set(230, 6)], columns: bench) == "230 × 6 · 6")
    }

    @Test("a hold's or carry's target names its time or distance")
    func measuredTarget() {
        let plank = SetColumns(tracking: .time, loadMode: .repsOnly)
        let hold = MeasureRange(seconds: Bounds(min: 30, max: 60))
        #expect(ExerciseReadout.target(hold, columns: plank, rpe: Bounds(min: 7, max: 8)) == "Target 0:30–1:00 @ 7–8")
        let carry = SetColumns(tracking: .weightDistance, loadMode: .weight, scale: .short)
        let yards = MeasureRange(distanceM: Bounds(min: 36.576, max: 54.864))
        #expect(ExerciseReadout.target(yards, columns: carry, rpe: nil) == "Target 40–60 yd")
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
        #expect(range == "Pick a weight that leaves 2–3 reps")
        let one = ExerciseReadout.effortHint(rpe: Bounds(min: 9, max: 9))
        #expect(one == "Pick a weight that leaves 1 rep")
        #expect(ExerciseReadout.effortHint(rpe: Bounds(min: 10, max: 10)) == "Go until you can't do another rep")
    }

    @Test("last time names the weight once while it holds, skipping warm-ups")
    func line() {
        let held = [set(135, 5, warmup: true), set(230, 6), set(230, 6), set(230, 5), set(230, 5)]
        #expect(ExerciseReadout.line(held) == "230 × 6 · 6 · 5 · 5")
        #expect(ExerciseReadout.line([set(230, 6), set(225, 5)]) == "230 × 6 · 225 × 5")
        #expect(ExerciseReadout.line([set(135, 5, warmup: true)]) == nil)
    }

    @Test("the top set is the heaviest, then the most reps")
    func top() {
        let top = ExerciseReadout.top([set(230, 6), set(240, 3), set(240, 4), set(300, 5, warmup: true)])
        #expect(top?.loadLb == 240)
        #expect(top?.reps == 4)
    }

    @Test("effort spans the rated sets")
    func effort() {
        #expect(ExerciseReadout.effort([set(230, 6, rpe: 8), set(230, 5, rpe: 9)]) == "RPE 8–9")
        #expect(ExerciseReadout.effort([set(230, 6, rpe: 8.5)]) == "RPE 9")
        #expect(ExerciseReadout.effort([set(230, 6)]) == nil)
    }
}

@MainActor
@Suite("What a set aims for")
struct ExerciseReadoutAimTests {
    @Test("the aim is the reps and the effort, in the lifter's own scale")
    func aim() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        let entry = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: log.start(), for: nil)
        entry.repsMin = 4
        entry.repsMax = 6
        entry.rpeMin = 7
        entry.rpeMax = 8
        #expect(ExerciseReadout.aim(of: entry, effort: .rpe) == "4–6, RPE 7–8")
        #expect(ExerciseReadout.aim(of: entry, effort: .repsLeft) == "4–6 reps, 2–3 left")
        #expect(ExerciseReadout.aim(of: entry, effort: nil) == "4–6 reps")
        entry.rpeMin = nil
        entry.rpeMax = nil
        #expect(ExerciseReadout.aim(of: entry, effort: .rpe) == "4–6 reps")
        entry.percent = 94
        entry.maxLb = 315
        #expect(ExerciseReadout.aim(of: entry, effort: .rpe) == "Your max: 315")
        #expect(ExerciseReadout.aim(of: entry, isAtTarget: false, effort: .rpe) == "4–6 reps")
    }

    @Test("a set with reps of its own aims for those, and the open last one for more")
    func ownReps() {
        let set = WorkoutSet(position: 1, row: .init(type: .working, loadLb: 200, reps: 5))
        set.ownReps = Bounds(min: 5, max: 5)
        #expect(ExerciseReadout.aim(of: set, effort: .rpe) == "5 reps")
        set.ownReps = Bounds(min: 1, max: 1)
        #expect(ExerciseReadout.aim(of: set, effort: .rpe) == "1 rep")
    }
}
