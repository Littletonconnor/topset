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

    @Test("sets too long for an estimate still draw: each session's heaviest weight")
    func topSet() {
        func fifteens(_ load: Double) -> [SetInput] { [SetInput(type: .working, loadLb: load, reps: 15, rpe: nil)] }
        let trends = LiftTrend.build(
            [
                .init(exerciseID: "leg-press", workoutID: "a", date: day(0), sets: fifteens(190)),
                .init(exerciseID: "leg-press", workoutID: "b", date: day(7), sets: fifteens(205)),
            ], exercise: { _ in (traits, .short) })
        #expect(trends["leg-press"]?.values == [190, 205])
        #expect(trends["leg-press"]?.climb == .topSet)
        #expect(trends["leg-press"]?.change == 15)
    }

    @Test("a lift's number is its page's: the best of three workouts, so one easy day never reads as lost strength")
    func easyDay() {
        let rows: [LiftTrend.Entry] = [(0, 370), (7, 376), (14, 350)].map { offset, load in
            .init(
                exerciseID: "bench", workoutID: "\(offset)", date: day(offset), sets: [single(Double(load))])
        }
        #expect(LiftTrend.build(rows, exercise: { _ in (traits, .short) })["bench"]?.values == [370, 376, 376])
    }

    @Test("a lift with no weight on it follows its most reps")
    func mostReps() {
        let bodyweight = ExerciseTraits(tracking: .reps, loadingType: .bodyweight, laterality: .bilateral)
        let rows: [LiftTrend.Entry] = [(0, [8, 7]), (7, [9, 8])].map { offset, reps in
            .init(
                exerciseID: "pull-up", workoutID: "\(offset)", date: day(offset),
                sets: reps.map { SetInput(type: .working, loadLb: nil, reps: $0, rpe: nil) })
        }
        let trend = LiftTrend.build(rows, exercise: { _ in (bodyweight, .short) })["pull-up"]
        #expect(trend?.climb == .reps)
        #expect(trend?.values == [8, 9])
    }

    @Test("an assisted lift's estimate counts the lifter's bodyweight")
    func assisted() {
        let assisted = ExerciseTraits(tracking: .assistedReps, loadingType: .machine, laterality: .bilateral)
        func sets(_ assist: Double) -> [SetInput] { [SetInput(type: .working, loadLb: assist, reps: 8, rpe: nil)] }
        let rows: [LiftTrend.Entry] = [
            .init(exerciseID: "assisted-pull-up", workoutID: "a", date: day(0), sets: sets(30)),
            .init(exerciseID: "assisted-pull-up", workoutID: "b", date: day(7), sets: sets(20)),
        ]
        #expect(LiftTrend.build(rows, exercise: { _ in (assisted, .short) })["assisted-pull-up"]?.values == [])
        let values = LiftTrend.build(rows, bodyweightLb: 180, exercise: { _ in (assisted, .short) })[
            "assisted-pull-up"]?.values
        #expect(values?.count == 2)
        #expect((values?.last ?? 0) > (values?.first ?? 0))
    }
}
