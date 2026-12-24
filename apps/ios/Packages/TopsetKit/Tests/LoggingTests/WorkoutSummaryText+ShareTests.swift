import Foundation
import Store
import Testing
import Training

@testable import Logging

@Suite("Summary share")
struct WorkoutSummaryTextShareTests {
    private func best(_ id: String, e1rm: Double, previous: Double?) -> WorkoutResult.Best {
        WorkoutResult.Best(
            exerciseID: id, name: id == "back-squat" ? "Back Squat" : "Barbell Bench Press",
            best: PersonalBest(e1rmLb: e1rm, set: SetInput(type: .working, loadLb: 245, reps: 6, rpe: 8)),
            previousLb: previous)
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

    @Test("the summary shares the workout first, then its biggest gain when something is new")
    func summaryPicks() {
        let small = best("barbell-bench-press", e1rm: 202, previous: 200)
        let big = best("back-squat", e1rm: 300, previous: 270)
        let workout = SharedWorkout(name: "Lower A", day: "Thursday", detail: "48 min", lines: [])
        let squat = SharedBest(exerciseID: "back-squat", name: "Back Squat", set: big.best.set)
        let both = WorkoutSummaryText.shareMoments(result(bests: [small, big]), workout: workout)
        #expect(both == [.workout(workout), .best(squat)])
        #expect(WorkoutSummaryText.shareMoments(result(bests: []), workout: workout) == [.workout(workout)])
    }
}
