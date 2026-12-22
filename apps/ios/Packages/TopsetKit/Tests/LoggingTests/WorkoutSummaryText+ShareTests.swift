import Foundation
import Store
import Testing
import Training

@testable import Logging

@Suite("Share card words")
struct WorkoutSummaryTextShareTests {
    private func best(_ id: String, e1rm: Double, previous: Double?) -> WorkoutResult.Best {
        WorkoutResult.Best(
            exerciseID: id, name: id == "back-squat" ? "Back Squat" : "Barbell Bench Press",
            best: PersonalBest(e1rmLb: e1rm, fromSet: "245 × 6 @ 8"), previousLb: previous)
    }

    private func result(bests: [WorkoutResult.Best], lifts: Int = 2) -> WorkoutResult {
        let next = (0..<lifts).map { index in
            WorkoutResult.NextTime(
                exerciseID: index == 0 ? "back-squat" : "barbell-bench-press", name: "Lift", loadLb: 200,
                because: "Hit 8, 8, 8.", decision: .hold,
                sets: [SetInput(type: .working, loadLb: 200, reps: 8, rpe: 8)])
        }
        return WorkoutResult(
            workoutID: "w", name: "Lower A", startedAt: Date(timeIntervalSince1970: 1_800_000_000),
            figures: WorkoutFigures(durationSeconds: 2_890, tonnageLb: 0, workingSets: 18), bests: bests,
            nextTimes: next)
    }

    @Test("a new best shows the set, the max and how far it moved, with a form without weights")
    func newBest() {
        let moment = WorkoutSummaryText.shareMoment(best("back-squat", e1rm: 300, previous: 285))
        #expect(moment.kind == .best)
        #expect(moment.title == "Back Squat")
        #expect(moment.exerciseID == "back-squat")
        #expect(moment.headline == "245 × 6 @ 8")
        #expect(moment.detail == "Est. max 300 lb, up 15 lb")
        #expect(moment.headlineWithoutWeights == "+5%")
        #expect(moment.detailWithoutWeights == "Est. max, up 5%")
    }

    @Test("a first best or a gain under a pound says the max alone")
    func firstBest() {
        let first = WorkoutSummaryText.shareMoment(best("back-squat", e1rm: 300, previous: nil))
        #expect(first.detail == "Est. max 300 lb")
        #expect(first.headlineWithoutWeights == "New best")
        #expect(first.detailWithoutWeights == "Est. max")
        let flat = WorkoutSummaryText.shareMoment(best("back-squat", e1rm: 300.2, previous: 300))
        #expect(flat.detail == "Est. max 300 lb")
    }

    @Test("the summary shares its biggest gain, and the workout when nothing is new")
    func summaryPick() {
        let small = best("barbell-bench-press", e1rm: 202, previous: 200)
        let big = best("back-squat", e1rm: 300, previous: 270)
        #expect(WorkoutSummaryText.shareMoment(result(bests: [small, big])).title == "Back Squat")
        let workout = WorkoutSummaryText.shareMoment(result(bests: []))
        #expect(workout.kind == .workout)
        #expect(workout.title == "Lower A")
        #expect(workout.headline == "48 min")
        #expect(workout.detail == "2 lifts · 18 sets")
        #expect(workout.detailWithoutWeights == workout.detail)
        #expect(workout.exerciseID == "back-squat")
    }

    @Test("the workout counts its new bests")
    func workoutCountsBests() {
        let moment = WorkoutSummaryText.workoutMoment(
            result(bests: [best("back-squat", e1rm: 300, previous: 290)], lifts: 1))
        #expect(moment.detail == "1 lift · 18 sets · 1 new best")
    }
}
