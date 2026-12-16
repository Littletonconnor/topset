import Store
import Testing
import Training

@testable import Logging

@Suite("Workout complete text")
struct WorkoutSummaryTextTests {
    private func next(
        _ decision: NextTargetResult.Decision, load: Double? = 200, reps: Bounds? = Bounds(min: 6, max: 8),
        added: Bool = false
    ) -> WorkoutResult.NextTime {
        WorkoutResult.NextTime(
            exerciseID: "barbell-bench-press", name: "Barbell Bench Press", loadLb: load, reps: reps,
            because: "Hit 8, 8, 8. Adding 5 lb.", decision: decision,
            sets: [
                SetInput(type: .working, loadLb: 195, reps: 8, rpe: 8),
                SetInput(type: .working, loadLb: 195, reps: 8, rpe: 8),
            ],
            addedLoad: added)
    }

    @Test("the verdict counts bests and the lifts whose weight goes up")
    func verdict() {
        let lifts = [next(.addLoad), next(.addLoad), next(.hold), next(.addReps)]
        #expect(WorkoutSummaryText.verdict(bests: 2, nextTimes: lifts) == "2 new bests. 2 lifts go up next time.")
        let one = WorkoutSummaryText.verdict(bests: 1, nextTimes: [next(.addLoad)])
        #expect(one == "1 new best. 1 lift goes up next time.")
        #expect(WorkoutSummaryText.verdict(bests: 0, nextTimes: [next(.hold)]) == "Same weights next time.")
    }

    @Test("a lift that drops or deloads is counted as going lighter, never as the same")
    func verdictLighter() {
        #expect(WorkoutSummaryText.verdict(bests: 0, nextTimes: [next(.drop)]) == "1 lift goes lighter next time.")
        let both = [next(.addLoad), next(.addLoad), next(.deload)]
        #expect(WorkoutSummaryText.verdict(bests: 0, nextTimes: both) == "2 lifts go up, 1 lighter next time.")
    }

    @Test("a best says how far the estimate moved")
    func best() {
        let best = WorkoutResult.Best(
            exerciseID: "barbell-bench-press", name: "Barbell Bench Press",
            best: PersonalBest(e1rmLb: 247.4, fromSet: "195 × 8 @ 8"), previousLb: 240)
        #expect(WorkoutSummaryText.best(best) == "Strongest yet. Est. max 247 lb, up 7 lb.")
        var flat = best
        flat.previousLb = 247.2
        #expect(WorkoutSummaryText.best(flat) == "Strongest yet. Est. max 247 lb.")
    }

    @Test("the target is the weight with its rep range, or reps alone without a weight")
    func target() {
        #expect(WorkoutSummaryText.target(next(.addLoad)) == .init(value: "200", unit: "lb", detail: "6–8 reps"))
        #expect(
            WorkoutSummaryText.target(next(.addReps, load: nil, reps: Bounds(min: 10, max: 10)))
                == .init(value: "10", unit: "reps", detail: nil))
        #expect(WorkoutSummaryText.target(next(.addLoad, load: 25, added: true))?.value == "+25")
        #expect(WorkoutSummaryText.target(next(.hold, load: nil, reps: nil)) == nil)
    }

    @Test("today's sets name the weight once while it holds")
    func sets() {
        #expect(WorkoutSummaryText.sets(next(.addLoad)) == "195 × 8 · 8")
    }

    @Test("only a lift still learning its weight gets a tag")
    func calibration() {
        #expect(WorkoutSummaryText.calibration(.finding) == "Finding its weight")
        #expect(WorkoutSummaryText.calibration(.settling) == "Settling in")
        #expect(WorkoutSummaryText.calibration(.calibrated) == nil)
    }
}
