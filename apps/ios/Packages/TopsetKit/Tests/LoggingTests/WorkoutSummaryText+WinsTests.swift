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

    private func lift(
        _ id: String, _ decision: NextTargetResult.Decision, load: Double = 200, sets: [SetInput]
    ) -> WorkoutResult.NextTime {
        WorkoutResult.NextTime(
            exerciseID: id, name: id, loadLb: load, reps: Bounds(min: 6, max: 8), because: "Hit 8, 8, 8. Adding 5 lb.",
            decision: decision, sets: sets, plannedSets: 3)
    }

    private func lift(_ id: String, sets: [SetInput], last: [SetInput], load: Double = 200) -> WorkoutResult.NextTime {
        var made = lift(id, .hold, load: load, sets: sets)
        made.lastTime = last
        return made
    }

    private func result(_ lifts: [WorkoutResult.NextTime], bests: [WorkoutResult.Best] = [], sets: Int = 9)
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
            exerciseID: "Bench", name: "Bench", best: PersonalBest(e1rmLb: 247, fromSet: "195 × 8 @ 8"),
            previousLb: 240)
        let moment = WorkoutSummaryText.moment(result([lift("Bench", .addLoad, sets: full)], bests: [best]))
        #expect(moment == .init(kind: .best, title: "New best", lines: ["Bench, est. max up 7 lb."]))
    }

    @Test("without a best, the biggest gain on last time is the moment; a flat day has none")
    func momentGain() {
        let squat = lift("Back Squat", sets: [set(225, 5)], last: [set(225, 4)], load: 225)
        let moment = WorkoutSummaryText.moment(result([squat]))
        #expect(moment?.kind == .gain)
        #expect(moment?.title == "1 more rep on Back Squat")
        #expect(WorkoutSummaryText.moment(result([lift("Row", sets: full, last: full)])) == nil)
    }

    @Test("went well names the lifts going up and every planned set done")
    func wentWell() {
        let lines = WorkoutSummaryText.wentWell(
            result([lift("Bench", .addLoad, sets: full), lift("Row", .addLoad, sets: full)]))
        #expect(lines.map(\.title) == ["2 lifts go up next time", "Every planned set done"])
        #expect(lines.first?.detail == "Bench, Row")
        #expect(lines.last?.detail == "6 of 6")
    }

    @Test("a day with nothing else still counts its sets under went well")
    func wentWellFallback() {
        let short = lift("Row", sets: [set(195, 5), set(195, 5)], last: [set(195, 8)])
        #expect(WorkoutSummaryText.wentWell(result([short], sets: 2)).map(\.title) == ["2 sets done"])
    }

    @Test("work on lists lifts short of the plan with why, and drops with the rule's reason")
    func workOn() {
        let short = lift("Press", .hold, load: 110, sets: [set(110, 7), set(110, 6), set(110, 5)])
        var drop = lift("Leg Press", .drop, load: 255, sets: full)
        drop.because = "No gain in 3 sessions."
        let lines = WorkoutSummaryText.workOn(result([short, drop, lift("Bench", .addLoad, sets: full)]))
        #expect(lines.map(\.kind) == [.work, .down])
        #expect(lines.first?.detail == "7, 6, 5: 1 of 3 sets under the 6–8 range.")
        #expect(lines.last?.title == "Leg Press drops to 255 lb")
        #expect(lines.last?.detail == "No gain in 3 sessions.")
    }

    @Test("next time lists the lifts going up; the rest stay the same behind one row")
    func nextTime() {
        let workout = result([
            lift("Bench", .addLoad, sets: full), lift("Row", .hold, sets: full),
            lift("Press", .hold, sets: [set(110, 5)]), lift("Leg Press", .drop, load: 255, sets: full),
        ])
        #expect(WorkoutSummaryText.goingUp(workout).map(\.exerciseID) == ["Bench"])
        #expect(WorkoutSummaryText.holding(workout).map(\.exerciseID) == ["Row", "Press"])
        #expect(WorkoutSummaryText.sameLabel(1) == "1 lift stays the same")
    }

    @Test("a day short on every lift still says what each lift loads next time")
    func nextTimeWhenEveryLiftIsShort() {
        let workout = result([
            lift("Press", .hold, sets: [set(110, 7), set(110, 7)]),
            lift("Row", .hold, sets: [set(195, 8), set(195, 8)]),
        ])
        #expect(WorkoutSummaryText.workOn(workout).count == 2)
        #expect(WorkoutSummaryText.goingUp(workout).isEmpty)
        #expect(WorkoutSummaryText.holding(workout).map(\.exerciseID) == ["Press", "Row"])
    }

    @Test("time, sets and lifts read as one line")
    func meta() {
        #expect(WorkoutSummaryText.meta(result([lift("Bench", .addLoad, sets: full)])) == "58:12 · 9 sets · 1 lift")
    }
}
