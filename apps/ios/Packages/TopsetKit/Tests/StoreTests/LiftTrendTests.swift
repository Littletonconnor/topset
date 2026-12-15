import Foundation
import Testing
import Training

@testable import Store

@Suite("Lift trend")
struct LiftTrendTests {
    func day(_ offset: Int) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + Double(offset) * 86_400) }
    func single(_ load: Double) -> SetInput { SetInput(type: .working, loadLb: load, reps: 1, rpe: nil) }
    let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)

    @Test("each lift's estimates oldest first, and the change across them")
    func trend() {
        let trends = LiftTrend.build(
            [
                .init(exerciseID: "squat", workoutID: "b", date: day(7), sets: [single(310)]),
                .init(exerciseID: "squat", workoutID: "a", date: day(0), sets: [single(300)]),
                .init(exerciseID: "bench", workoutID: "a", date: day(0), sets: [single(200)]),
            ], exercise: { _ in (traits, .short) })
        #expect(trends["squat"]?.values == [300, 310])
        #expect(trends["squat"]?.change == 10)
        #expect(trends["bench"]?.change == nil)
        #expect(trends["bench"]?.latest == 200)
    }
}
