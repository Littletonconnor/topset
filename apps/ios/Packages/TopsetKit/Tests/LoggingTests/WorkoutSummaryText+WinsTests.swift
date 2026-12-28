import Foundation
import Store
import Testing
import Training

@testable import Logging

@Suite("Workout complete: went well and work on")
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

    @Test("new bests are the moment, with how far each est. max moved")
    func momentBests() {
        let best = WorkoutResult.Best(
            exerciseID: "Bench", name: "Bench",
            best: PersonalBest(e1rmLb: 247, set: SetInput(type: .working, loadLb: 195, reps: 8, rpe: 8)),
            previousLb: 240)
        let moment = WorkoutSummaryText.moment(result([lift("Bench", .addLoad, sets: full)], bests: [best]))
        #expect(
            moment
                == .init(
                    kind: .best, title: "New best", lines: ["Bench, est. max up 7 lb."],
                    picture: .bar(exerciseID: "Bench", loadLb: 195)))
    }

    @Test("without a best, the biggest gain on last time is the moment; a flat day has none")
    func momentGain() {
        let squat = lift("Back Squat", sets: [set(225, 5)], last: [set(225, 4)], load: 225)
        let moment = WorkoutSummaryText.moment(result([squat]))
        #expect(moment?.kind == .gain)
        #expect(moment?.title == "1 more rep on Back Squat")
        #expect(moment?.picture == .lift(exerciseID: "Back Squat"))
        #expect(WorkoutSummaryText.moment(result([lift("Row", sets: full, last: full)])) == nil)
    }

    @Test("went well is about today: every planned set done, and next time's weights stay in Next time")
    func wentWell() {
        let lines = WorkoutSummaryText.wentWell(
            result([lift("Bench", .addLoad, sets: full), lift("Row", .addLoad, sets: full)]))
        #expect(lines.map(\.title) == ["Every planned set done"])
        // The sets are counted under the title already.
        #expect(lines.last?.detail == nil)
    }

    @Test("a lift left out of the workout means not every planned set was done")
    func wentWellSkippedLift() {
        var workout = result([lift("Bench", .addLoad, sets: full), lift("Row", .addLoad, sets: full)])
        workout.skippedLifts = 1
        #expect(WorkoutSummaryText.wentWell(workout).isEmpty)
    }

    @Test("a day with neither has nothing under went well")
    func wentWellEmpty() {
        let short = lift("Row", sets: [set(195, 5), set(195, 5)], last: [set(195, 8)])
        #expect(WorkoutSummaryText.wentWell(result([short], sets: 2)).isEmpty)
    }

    @Test("work on lists lifts short of the plan with why, and drops with the rule's reason")
    func workOn() {
        let short = lift("Press", .hold, load: 110, sets: [set(110, 7), set(110, 6), set(110, 5)])
        var drop = lift("Leg Press", .drop, load: 255, sets: full)
        drop.because = "No gain in 3 sessions."
        let lines = WorkoutSummaryText.workOn(result([short, drop, lift("Bench", .addLoad, sets: full)]))
        #expect(lines.map(\.kind) == [.work, .down])
        #expect(lines.first?.detail == "7, 6, 5: 1 of 3 sets under the 6–8 range.")
        #expect(lines.last?.title == "Leg Press")
        #expect(lines.last?.detail == "No gain in 3 sessions.")
    }

    @Test("next time lists the lifts going up, then the ones coming down; the rest stay the same behind one row")
    func nextTime() {
        let next = WorkoutSummaryText.NextTimes(
            result([
                lift("Leg Press", .drop, load: 155, sets: full), lift("Bench", .addLoad, sets: full),
                lift("Row", .hold, load: 195, sets: full), lift("Press", .hold, load: 110, sets: [set(110, 5)]),
            ]))
        #expect(next.up.map(\.exerciseID) == ["Bench"])
        #expect(next.down.map(\.exerciseID) == ["Leg Press"])
        #expect(next.moving.map(\.exerciseID) == ["Bench", "Leg Press"])
        #expect(next.same.map(\.exerciseID) == ["Row", "Press"])
        #expect(next.note == nil)
        #expect(WorkoutSummaryText.sameLabel(1) == "1 lift stays the same")
    }

    @Test("next time leaves out a lift only warmed up for")
    func nextTimeSkipsWarmUps() {
        let warmedUp = lift("Row", .hold, sets: [SetInput(type: .warmup, loadLb: 75, reps: 8, rpe: nil)])
        let next = WorkoutSummaryText.NextTimes(result([lift("Bench", .addLoad, sets: full), warmedUp]))
        #expect(next.up.map(\.exerciseID) == ["Bench"])
        #expect(next.same.isEmpty)
    }

    @Test("a day short on every lift still says what each lift loads next time")
    func nextTimeWhenEveryLiftIsShort() {
        let workout = result([
            lift("Press", .hold, load: 110, sets: [set(110, 7), set(110, 7)]),
            lift("Row", .hold, load: 195, sets: [set(195, 8), set(195, 8)]),
        ])
        #expect(WorkoutSummaryText.workOn(workout).count == 2)
        let next = WorkoutSummaryText.NextTimes(workout)
        #expect(next.moving.isEmpty)
        #expect(next.same.map(\.exerciseID) == ["Press", "Row"])
    }

    @Test("time, sets and lifts read as one line")
    func meta() {
        #expect(WorkoutSummaryText.meta(result([lift("Bench", .addLoad, sets: full)])) == "58:12 · 9 sets · 1 lift")
        // A lift only warmed up for is not one of the workout's lifts.
        let warmedUp = lift("Row", .hold, sets: [SetInput(type: .warmup, loadLb: 75, reps: 8, rpe: nil)])
        #expect(
            WorkoutSummaryText.meta(result([lift("Bench", .addLoad, sets: full), warmedUp]))
                == "58:12 · 9 sets · 1 lift")
    }
}

extension WorkoutSummaryTextWinsTests {
    @Test("after a deload the lifts go back up, and lighter sets leave nothing to work on")
    func deload() {
        let light = [SetInput](repeating: SetInput(type: .working, loadLb: 175, reps: 5, rpe: 6), count: 2)
        var workout = result([
            lift("Bench", .hold, load: 195, sets: light), lift("Row", .hold, load: 195, sets: light),
        ])
        workout.deload = true
        let next = WorkoutSummaryText.NextTimes(workout)
        #expect(next.up.map(\.exerciseID) == ["Bench", "Row"])
        #expect(next.same.isEmpty)
        #expect(next.note == "2 lifts go back up after the deload")
        #expect(WorkoutSummaryText.workOn(workout).isEmpty)
        #expect(WorkoutSummaryText.why(next.up[0]) == next.up[0].because)
        #expect(WorkoutSummaryText.goal(next.up[0]) == nil)
        workout.nextTimes.removeLast()
        #expect(WorkoutSummaryText.NextTimes(workout).note == "1 lift goes back up after the deload")
    }
}
