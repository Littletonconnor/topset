import Foundation
import Testing
import Training

@testable import Store

@Suite("Workout share")
struct WorkoutShareTests {
    private func row(_ load: Double?, _ reps: Int, rpe: Double? = 8, type: SetType = .working) -> SetInput {
        SetInput(type: type, loadLb: load, reps: reps, rpe: rpe)
    }

    private var squat: WorkoutShare.Lift {
        .init(
            exerciseID: "back-squat", name: "Back Squat",
            sets: [row(275, 5, type: .warmup), row(245, 5), row(245, 6), row(225, 10), row(135, 12, type: .drop)],
            isBest: true)
    }

    private func share(_ lifts: [WorkoutShare.Lift], seconds: Int = 2_890) -> ShareMoment {
        WorkoutShare.moment(
            name: "Lower A", startedAt: Date(timeIntervalSince1970: 1_800_000_000), seconds: seconds, lifts: lifts)
    }

    @Test("a lift shows its heaviest working set at the most reps, or its sets without weights")
    func topSet() {
        let line = share([squat]).lines.first
        #expect(line?.figure == "245 × 6 @ 8")
        #expect(line?.figureWithoutWeights == "3 sets")
        #expect(line?.isBest == true)
    }

    @Test("a lift in reps alone, and one the catalog lacks, still read")
    func otherLifts() {
        let pullUp = WorkoutShare.Lift(
            exerciseID: "pull-up", name: "Pull-Up", sets: [row(nil, 12, rpe: 9), row(nil, 10)])
        #expect(WorkoutShare.topSet(pullUp) == "12 reps @ 9")
        let own = WorkoutShare.Lift(exerciseID: "not-in-catalog", name: "Mine", sets: [row(50, 8, rpe: nil)])
        #expect(WorkoutShare.topSet(own) == "50 × 8")
    }

    @Test("the card says how long, how many sets and new bests; a lift done twice reads once")
    func figures() {
        let again = WorkoutShare.Lift(exerciseID: "back-squat", name: "Back Squat", sets: [row(255, 3)])
        let skipped = WorkoutShare.Lift(exerciseID: "deadlift", name: "Deadlift", sets: [])
        let moment = share([squat, skipped, again])
        #expect(moment.detail == "48 min · 4 sets · 1 new best")
        #expect(moment.lines.map(\.figure) == ["255 × 3 @ 8"])
        #expect(share([squat], seconds: 0).detail == "3 sets · 1 new best")
    }

    @Test("as text, the unit is named once over the sets and left out with the weights")
    func text() {
        let moment = share([squat])
        let shown = moment.text(weights: true, unit: .pounds)
        #expect(shown.hasPrefix("Lower A\n"))
        #expect(shown.hasSuffix("\n\nTop sets, weights in lb\nBack Squat: 245 × 6 @ 8, new best"))
        #expect(moment.text(weights: false).hasSuffix("\n\nBack Squat: 3 sets, new best"))
    }
}
