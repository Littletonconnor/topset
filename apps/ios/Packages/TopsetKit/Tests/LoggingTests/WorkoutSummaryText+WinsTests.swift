import DesignSystem
import Foundation
import Store
import Testing
import Training

@testable import Logging

@Suite("Workout complete: one big thing, then every lift")
struct WorkoutSummaryTextWinsTests {
    private func set(_ load: Double, _ reps: Int) -> SetInput {
        SetInput(type: .working, loadLb: load, reps: reps, rpe: 8)
    }

    func lift(
        _ id: String, _ decision: NextTargetResult.Decision, load: Double = 200, sets: [SetInput]
    ) -> WorkoutResult.NextTime {
        WorkoutResult.NextTime(
            exerciseID: id, name: id, loadLb: load, reps: Bounds(min: 6, max: 8), because: "Hit 8, 8, 8. Adding 5 lb.",
            decision: decision, sets: sets, plannedSets: 3)
    }

    func lift(_ id: String, sets: [SetInput], last: [SetInput], load: Double = 200) -> WorkoutResult.NextTime {
        var made = lift(id, .hold, load: load, sets: sets)
        made.lastTime = last
        return made
    }

    func result(_ lifts: [WorkoutResult.NextTime], bests: [WorkoutResult.Best] = [], sets: Int = 9)
        -> WorkoutResult
    {
        WorkoutResult(
            workoutID: "w", name: "Upper A", startedAt: .now,
            figures: WorkoutFigures(durationSeconds: 3492, tonnageLb: 0, workingSets: sets), bests: bests,
            nextTimes: lifts)
    }

    private let full = [SetInput](repeating: SetInput(type: .working, loadLb: 195, reps: 8, rpe: 8), count: 3)

    private func best(_ name: String, from previous: Double?) -> WorkoutResult.Best {
        WorkoutResult.Best(
            exerciseID: name, name: name,
            best: PersonalBest(e1rmLb: 247, set: SetInput(type: .working, loadLb: 195, reps: 8, rpe: 8)),
            previousLb: previous)
    }

    @Test("a new best is the big line, with its set, how far the est. max moved and its bar")
    func heroBest() {
        let one = WorkoutSummaryText.Summary(
            result([lift("Bench", .addLoad, sets: full)], bests: [best("Bench", from: 240)]))
        #expect(
            one.hero
                == .init(
                    title: "New best", detail: "Bench 195 × 8, est. max up 7 lb",
                    bar: .init(exerciseID: "Bench", loadLb: 195)))
        #expect(one.bests == ["Bench"])
        #expect(one.lifts == [WorkoutFloor.Lift("Bench", sets: 3, isBest: true)])
        let two = WorkoutSummaryText.bestHero(result([], bests: [best("Bench", from: nil), best("Row", from: 247)]))
        #expect(two?.title == "2 new bests")
        #expect(two?.detail == "Bench 195 × 8, est. max 247 lb\nRow 195 × 8, est. max 247 lb")
    }

    @Test("any other day leads with its sets, over the biggest gain or that the plan was kept")
    func heroPlain() {
        let squat = lift("Back Squat", sets: [set(225, 5)], last: [set(225, 4)], load: 225)
        let gain = WorkoutSummaryText.Summary(result([squat]))
        #expect(gain.hero == .init(title: "9 sets", detail: "1 more rep than last time on Back Squat"))
        #expect(gain.eyebrow == "Upper A · 58 min")
        let kept = result([lift("Bench", .addLoad, sets: full), lift("Row", .addLoad, sets: full)])
        #expect(WorkoutSummaryText.plainHero(kept).detail == "Every planned set done")
        var skipped = kept
        skipped.skippedLifts = 1
        #expect(WorkoutSummaryText.plainHero(skipped).detail == nil)
        let short = lift("Row", sets: [set(195, 5)], last: [set(195, 8)])
        #expect(WorkoutSummaryText.plainHero(result([short], sets: 1)) == .init(title: "1 set"))
    }

    @Test("a lift short of its plan says how on its own row; one coming down says so beside its weight")
    func fellShort() {
        let short = lift("Press", .hold, load: 110, sets: [set(110, 7), set(110, 6), set(110, 5)])
        let summary = WorkoutSummaryText.Summary(
            result([short, lift("Leg Press", .drop, load: 255, sets: full), lift("Bench", .addLoad, sets: full)]))
        #expect(summary.short == ["Press": "7, 6, 5: 1 of 3 sets under the 6–8 range."])
    }

    @Test("every lift is listed once in the order it was done, and the guide points at the first that goes up")
    func nextTime() {
        let next = WorkoutSummaryText.NextTimes(
            result([
                lift("Leg Press", .drop, load: 155, sets: full), lift("Row", .hold, load: 195, sets: full),
                lift("Bench", .addLoad, sets: full),
            ]))
        #expect(next.lifts.map(\.exerciseID) == ["Leg Press", "Row", "Bench"])
        #expect(next.leading?.exerciseID == "Bench")
        #expect(next.note == nil)
        let still = WorkoutSummaryText.NextTimes(result([lift("Row", .hold, load: 195, sets: full)]))
        #expect(still.leading?.exerciseID == "Row")
    }

    @Test("next time leaves out a lift only warmed up for")
    func nextTimeSkipsWarmUps() {
        let warmedUp = lift("Row", .hold, sets: [SetInput(type: .warmup, loadLb: 75, reps: 8, rpe: nil)])
        let next = WorkoutSummaryText.NextTimes(result([lift("Bench", .addLoad, sets: full), warmedUp]))
        #expect(next.lifts.map(\.exerciseID) == ["Bench"])
    }
}

extension WorkoutSummaryTextWinsTests {
    @Test("after a deload the lifts go back up, and lighter sets leave nothing short")
    func deload() {
        let light = [SetInput](repeating: SetInput(type: .working, loadLb: 175, reps: 5, rpe: 6), count: 2)
        var workout = result([
            lift("Bench", .hold, load: 195, sets: light), lift("Row", .hold, load: 195, sets: light),
        ])
        workout.deload = true
        let next = WorkoutSummaryText.NextTimes(workout)
        #expect(next.lifts.map(\.exerciseID) == ["Bench", "Row"])
        #expect(next.note == "2 lifts go back up after the deload")
        #expect(WorkoutSummaryText.Summary(workout).short.isEmpty)
        #expect(WorkoutSummaryText.why(next.lifts[0]) == next.lifts[0].because)
        #expect(WorkoutSummaryText.goal(next.lifts[0]) == nil)
        workout.nextTimes.removeLast()
        #expect(WorkoutSummaryText.NextTimes(workout).note == "1 lift goes back up after the deload")
    }
}
