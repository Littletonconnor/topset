import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("Lift dots: weight over time")
struct LiftDotsTests {
    let press = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)

    func day(_ offset: Int) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + Double(offset) * 86_400) }

    func set(_ load: Double?, _ reps: Int = 8, warmup: Bool = false) -> SetInput {
        SetInput(type: warmup ? .warmup : .working, loadLb: load, reps: reps, rpe: 8)
    }

    /// One workout a day given, each with one working set.
    func history(_ workouts: [(Int, SetInput)], _ traits: ExerciseTraits? = nil) -> ExerciseHistory {
        ExerciseHistory(
            workouts.map { (id: "d\($0.0)", date: day($0.0), sets: [$0.1]) }, traits: traits ?? press)
    }

    func dots(_ loads: [(Int, Double)]) -> LiftDots {
        LiftDots(history(loads.map { ($0.0, set($0.1)) }), since: .distantPast)
    }

    func since(_ offset: Int) -> String { LiftGain.sinceText(day(offset)) }

    @Test("a dot for every workout at its heaviest working set")
    func heaviest() {
        let lift = LiftDots(
            ExerciseHistory(
                [(id: "a", date: day(0), sets: [set(300, 1, warmup: true), set(200, 6), set(210, 4)])], traits: press),
            since: .distantPast)
        #expect(lift.measure == .weight)
        #expect(lift.dots.map(\.value) == [210])
        #expect(lift.dots.first?.sets == "4 reps")
        #expect(lift.change == .note("On \(day(0).formatted(.dateTime.month(.abbreviated).day()))"))
    }

    @Test("the weight now, and how far it came over the range")
    func gain() {
        let lift = dots([(0, 135), (7, 140), (14, 145)])
        #expect(lift.now == 145)
        #expect(lift.change == .better("10 lb", since: since(0)))
        #expect(dots([(0, 145), (7, 140), (14, 135), (18, 135), (21, 135)]).change == .note("10 lb lower \(since(0))"))
    }

    @Test("one lighter day is a lower dot, never lost strength")
    func lighterDay() {
        let lift = dots([(0, 200), (7, 205), (14, 210), (21, 185)])
        #expect(lift.now == 210)
        #expect(lift.dots.last?.value == 185)
        #expect(lift.dots.last?.isLight == false)
        #expect(lift.change == .better("10 lb", since: since(0)))
    }

    @Test("warm-ups logged alone keep their dot, faint and off the line")
    func warmUps() {
        let lift = dots([(0, 200), (7, 60), (14, 205)])
        #expect(lift.dots.map(\.isLight) == [false, true, false])
        #expect(lift.now == 205)
    }

    @Test("held for half the range, the news is how long it has held")
    func stuck() {
        let lift = dots([(0, 200), (7, 205), (14, 210), (21, 210), (28, 210), (35, 210), (42, 210)])
        #expect(lift.change == .note("Same \(since(14))"))
        #expect(dots([(0, 220), (7, 200), (14, 200), (21, 200), (28, 200)]).change == .note("Same \(since(7))"))
        #expect(dots([(0, 200), (7, 200)]).change == .note("Same \(since(0))"))
        // The same three weeks at the end of a long climb still read as the climb.
        let long = dots((0..<20).map { ($0 * 7, 100 + Double($0) * 5) } + [(140, 195), (147, 195), (154, 195)])
        #expect(long.change == .better("95 lb", since: since(0)))
    }

    @Test("back after three weeks off under the best, it says the best still stands")
    func afterBreak() {
        let lift = dots([(0, 225), (7, 225), (35, 205)])
        #expect(lift.now == 205)
        let date = day(0).formatted(.dateTime.month(.abbreviated).day())
        #expect(lift.change == .note("Best: 225 lb, from \(date)"))
        #expect(dots([(0, 225), (28, 230)]).change == .better("5 lb", since: since(0)))
    }

    @Test("with no weight logged the dots are the most reps")
    func reps() {
        let pullUp = ExerciseTraits(tracking: .weightReps, loadingType: .bodyweight, laterality: .bilateral)
        let lift = LiftDots(
            history([(0, set(nil, 6)), (7, set(nil, 7))], pullUp), since: .distantPast, bodyweight: true)
        #expect(lift.measure == .reps)
        #expect(lift.now == 7)
        #expect(lift.change == .better("1 rep", since: since(0)))
    }

    @Test("weight hung on a bodyweight lift counts up from none")
    func added() {
        let dip = ExerciseTraits(tracking: .weightReps, loadingType: .bodyweight, laterality: .bilateral)
        let lift = LiftDots(
            history([(0, set(nil)), (7, set(10)), (14, set(25))], dip), since: .distantPast, bodyweight: true)
        #expect(lift.measure == .added)
        #expect(lift.dots.map(\.value) == [0, 10, 25])
        #expect(lift.change == .better("25 lb", since: since(0)))
    }

    @Test("less help is progress")
    func help() {
        let assisted = ExerciseTraits(tracking: .assistedReps, loadingType: .machine, laterality: .bilateral)
        let lift = LiftDots(history([(0, set(60)), (7, set(55)), (14, set(50))], assisted), since: .distantPast)
        #expect(lift.measure == .help)
        #expect(lift.now == 50)
        #expect(lift.change == .better("10 lb", since: since(0)))
    }

    @Test("a range with no workouts asks for a longer one")
    func emptyRange() {
        let lift = LiftDots(history([(0, set(200))]), since: day(30), now: day(60))
        #expect(lift.dots.isEmpty)
        #expect(lift.now == nil)
        #expect(lift.change == .note(LiftDots.emptyNote))
        let warmUps = LiftDots(history([(0, set(45, warmup: true))]), since: .distantPast)
        #expect(warmUps.change == .note(LiftDots.startNote))
    }

    @Test("a hold's dots are its longest each time, and a shorter one says so")
    func holds() {
        func hold(_ seconds: Double) -> SetInput {
            SetInput(type: .working, loadLb: nil, reps: nil, rpe: nil, durationS: seconds)
        }
        let plank = ExerciseTraits(tracking: .time, loadingType: .bodyweight, laterality: .bilateral)
        let lift = LiftDots(history([(0, hold(40)), (7, hold(65))], plank), since: .distantPast, bodyweight: true)
        #expect(lift.measure == .hold)
        #expect(lift.now == 65)
        #expect(lift.change == .better("0:25", since: since(0)))
        #expect(LiftDots.change(lift.dots.reversed(), now: 40, .hold) == .note("0:25 shorter \(since(7))"))
    }

    @Test("a carry's dots are its heaviest, in the weight's own unit")
    func carries() {
        let farmer = ExerciseTraits(tracking: .weightDistance, loadingType: .dumbbell, laterality: .bilateral)
        let carry = SetInput(type: .working, loadLb: 70, reps: nil, rpe: nil, distanceM: 36)
        let lift = LiftDots(history([(0, carry)], farmer), since: .distantPast)
        #expect(lift.measure == .weight)
        #expect(lift.now == 70)
    }

    @Test("a dot keeps the most reps at its weight, and none where the number is the reps")
    func mostReps() {
        let lift = LiftDots(
            ExerciseHistory([(id: "a", date: day(0), sets: [set(185, 12), set(210, 5), set(210, 6)])], traits: press),
            since: .distantPast)
        #expect(lift.dots.first?.reps == 6)
        let pullUp = ExerciseTraits(tracking: .weightReps, loadingType: .bodyweight, laterality: .bilateral)
        #expect(LiftDots(history([(0, set(nil, 9))], pullUp), since: .distantPast).dots.first?.reps == nil)
    }

    @Test("ten years of workouts stay quick")
    func quick() throws {
        let long = dots((0..<1_040).map { ($0 * 3, Double(135 + $0 % 120)) })
        #expect(long.dots.count == 1_040)
        let source = history((0..<1_040).map { ($0 * 3, set(Double(135 + $0 % 120))) })
        let clock = ContinuousClock()
        let times = (0..<5).map { _ in clock.measure { _ = LiftDots(source, since: .distantPast) } }
        #expect(try #require(times.min()) < .milliseconds(200))
    }
}
