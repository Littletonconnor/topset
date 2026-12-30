import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("The workouts of a max day build-up")
struct WorkoutLogMaxDayTests {
    let plans: ProgramBookMaxDayTests
    let log: WorkoutLog

    init() throws {
        plans = try ProgramBookMaxDayTests()
        log = WorkoutLog(context: plans.container.mainContext, defaults: plans.defaults)
    }

    private var defaults: UserDefaults { plans.defaults }

    private func work(_ exercise: WorkoutExercise) -> [WorkoutSet] {
        exercise.orderedSets.filter { $0.type.isWork }
    }

    /// The max day under way, and its squat.
    private func testing() throws -> (Workout, WorkoutExercise) {
        let (_, run) = try plans.running()
        let workout = log.startMaxDay(run, at: ProgramBookMaxDayTests.day(40))
        return (workout, try #require(workout.orderedExercises.first))
    }

    @Test("week 5 opens with one heavy rep, then lighter sets of two, and that rep sets the attempts")
    func weekFive() throws {
        let (program, _) = try plans.running()
        let friday = try #require(program.current?.plan.days.last)
        // Trained the week before, so nothing is taken back for time away.
        _ = log.finish(
            log.start(friday, for: nil, at: ProgramBookMaxDayTests.day(25)), at: ProgramBookMaxDayTests.day(25))
        let date = ProgramBookMaxDayTests.day(32)
        let workout = log.start(friday, for: nil, at: date)
        let squat = try #require(workout.orderedExercises.first { $0.exerciseID == "back-squat" })
        #expect(work(squat).map(\.reps) == [1, 2, 2])
        #expect(work(squat).map(\.loadLb) == [295, 250, 250])
        let single = try #require(work(squat).first)
        log.log(single, via: .row, restSeconds: 0, at: date)
        log.rate(single, rpe: 9)
        _ = log.finish(workout, at: date)
        let lift = try #require(MaxDayRun.current(defaults, at: date)?.lifts.first)
        #expect(lift.attempts(unit: .pounds).loads == [285, 305, 315])
    }

    @Test("the day has three attempts at each lift, warmed up, with five minutes between")
    func theDay() throws {
        let (workout, squat) = try testing()
        #expect(workout.orderedExercises.map(\.exerciseID) == ["back-squat", "barbell-bench-press"])
        #expect(work(squat).map(\.loadLb) == [285, 305, 315])
        #expect(work(squat).allSatisfy { $0.reps == 1 })
        #expect(squat.orderedSets.first?.type == .warmup)
        #expect(squat.restSeconds == 300)
        #expect(MaxDayRun.read(defaults)?.workoutID == workout.id)
    }

    @Test("reps left picks the next attempt", arguments: [(MaxDay.Left.twoOrMore, 305.0), (.one, 295), (.none, 290)])
    func next(left: MaxDay.Left, load: Double) throws {
        let (_, squat) = try testing()
        let first = try #require(work(squat).first)
        log.log(first, via: .row, restSeconds: 300)
        #expect(log.nextLoad(after: first, left: left) == load)
        log.pickNext(after: first, left: left)
        #expect(work(squat)[1].loadLb == load)
        #expect((work(squat)[2].loadLb ?? 0) > load)
        #expect(first.rpe == left.rpe)
    }

    @Test("a miss keeps the weight and spends an attempt, and Undo takes it back")
    func missed() throws {
        let (workout, squat) = try testing()
        let first = try #require(work(squat).first)
        log.log(first, via: .row, restSeconds: 300)
        let undo = try #require(log.miss(work(squat)[1]))
        #expect(work(squat).map(\.loadLb) == [285, 305])
        #expect(workout.restTotalSeconds == 300)
        #expect(MaxDayRun.read(defaults)?.lifts.first?.missed == [305])
        log.undo(undo)
        #expect(work(squat).map(\.loadLb) == [285, 305, 315])
        #expect(MaxDayRun.read(defaults)?.lifts.first?.missed == [])
    }

    @Test("Undo of a miss leaves a workout finished meanwhile as it was lifted")
    func missedThenFinished() throws {
        let (workout, squat) = try testing()
        log.log(try #require(work(squat).first), via: .row, restSeconds: 300)
        let undo = try #require(log.miss(work(squat)[1]))
        _ = log.finish(workout)
        log.undo(undo)
        #expect(work(squat).map(\.loadLb) == [285])
    }

    @Test("stopping early keeps the best attempt, and finishing ends the build-up")
    func stopAndFinish() throws {
        let (workout, squat) = try testing()
        log.log(try #require(work(squat).first), via: .row, restSeconds: 300)
        log.stopAttempts(at: squat)
        #expect(work(squat).count == 1)
        _ = log.finish(workout, at: ProgramBookMaxDayTests.day(40))
        let run = try #require(MaxDayRun.read(defaults))
        #expect(run.isDone)
        #expect(run.lifts.map(\.bestLb) == [285, nil])
        #expect(MaxDayRun.current(defaults, at: ProgramBookMaxDayTests.day(40)) == nil)
    }

    @Test("a max day finished days later still keeps its maxes")
    func finishedLate() throws {
        let (workout, squat) = try testing()
        log.log(
            try #require(work(squat).first), via: .row, restSeconds: 300, at: ProgramBookMaxDayTests.day(40))
        _ = log.finish(workout, at: ProgramBookMaxDayTests.day(43))
        let run = try #require(MaxDayRun.read(defaults))
        #expect(run.isDone)
        #expect(run.lifts.first?.bestLb == 285)
    }
}
