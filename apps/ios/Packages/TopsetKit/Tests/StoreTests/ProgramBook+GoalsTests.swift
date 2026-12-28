import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

extension ProgramBookTests {
    /// Bench sessions every other day from `from`, 5 lb heavier every second one, 8 reps @ 8.
    func logBench(sessions: Int, from start: Int) throws {
        let log = WorkoutLog(context: container.mainContext)
        for session in 0..<sessions {
            let date = Self.day(start + session * 2)
            let workout = log.start(at: date)
            workout.programID = book.activeProgram()?.id
            let entry = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
            for set in entry.orderedSets where set.type != .warmup {
                log.update(set, loadLb: 185 + Double(session / 2) * 5, reps: 8)
                log.log(set, via: .row, restSeconds: 0, at: date)
                log.rate(set, rpe: 8)
            }
            _ = log.finish(workout, at: date)
        }
    }

    @Test("a block goal is a set by the end of the last full week, and setting it again moves the same goal")
    func setGoal() throws {
        let program = book.start(Self.sixWeeks, startOn: Self.day(-14))
        let first = try #require(
            book.setGoal(GoalSet(loadLb: 200, reps: 6), exerciseID: "barbell-bench-press", for: program))
        #expect(first.kind == "lift_set")
        #expect(first.programID == program.id)
        #expect(first.isBlockGoal)
        #expect(
            first.by == LocalDate.string(for: try #require(program.calendar).lastDate(week: Self.sixWeeks.lastFullWeek))
        )
        #expect(ProgramBookTests.plan.lastFullWeek == 8)
        let moved = try #require(
            book.setGoal(GoalSet(loadLb: 205, reps: 5), exerciseID: "barbell-bench-press", for: program))
        #expect(moved.id == first.id)
        let goals = CheckInBuilder(context: container.mainContext).goals(of: program.id)
        #expect(goals.count == 1)
        #expect(goals.first?.loadLb == 205)
        #expect(goals.first?.reps == 5)
    }

    @Test("each main lift with sets gets Topset's goal, and one the lifter set stays")
    func missingGoals() async throws {
        try logBench(sessions: 3, from: -24)
        let program = book.start(Self.sixWeeks, startOn: Self.day(0), at: Self.day(0))
        #expect(book.isMissingGoals(program, at: Self.day(0)))
        await book.setMissingGoals(at: Self.day(0))
        let builder = CheckInBuilder(context: container.mainContext)
        let goals = try #require(builder.programGoals(program, at: Self.day(0)))
        let bench = try #require(goals.goals.first { $0.exerciseID == "barbell-bench-press" })
        #expect(bench.current == bench.offer?.choices.challenging)
        #expect(bench.progress != nil)
        // Nothing to say until a week is finished.
        #expect(bench.status == nil)
        #expect(goals.weeksDone == 0)

        book.setGoal(GoalSet(loadLb: 300, reps: 3), exerciseID: "barbell-bench-press", for: program)
        await book.setMissingGoals(at: Self.day(1))
        #expect(builder.goals(of: program.id).first { $0.exerciseID == "barbell-bench-press" }?.loadLb == 300)
    }

    @Test("a lift with no sets waits for its first, and a program not started yet sets nothing")
    func goalsWait() async throws {
        let program = book.start(Self.sixWeeks, startOn: Self.day(0), at: Self.day(0))
        await book.setMissingGoals(at: Self.day(0))
        let builder = CheckInBuilder(context: container.mainContext)
        #expect(builder.goals(of: program.id).isEmpty)
        try logBench(sessions: 1, from: 0)
        #expect(!book.isMissingGoals(program, at: Self.day(-1)))
        await book.setMissingGoals(at: Self.day(1))
        #expect(builder.goals(of: program.id).map(\.exerciseID) == ["barbell-bench-press"])
    }

    @Test("a goal says the day it was hit, and the next ones to pick start from there")
    func hitGoal() throws {
        try logBench(sessions: 3, from: -24)
        let program = book.start(Self.sixWeeks, startOn: Self.day(-14), at: Self.day(-15))
        try logBench(sessions: 6, from: -13)
        book.setGoal(GoalSet(loadLb: 190, reps: 8), exerciseID: "barbell-bench-press", for: program)
        let builder = CheckInBuilder(context: container.mainContext)
        let goals = try #require(builder.programGoals(program, at: Self.day(0)))
        let bench = try #require(goals.goals.first { $0.exerciseID == "barbell-bench-press" })
        #expect(bench.status == .reached)
        #expect(bench.hitOn != nil)
        #expect(goals.tally.hit == 1)
        let now = try #require(bench.progress?.now)
        #expect(try #require(bench.offer).choices.challenging.e1rm > now.e1rm)
    }

    @Test("two phones that each set a lift's goal keep one, the first made")
    func onePerLift() throws {
        let program = book.start(Self.sixWeeks, startOn: Self.day(-14))
        let first = try #require(
            book.setGoal(GoalSet(loadLb: 200, reps: 6), exerciseID: "barbell-bench-press", for: program))
        let other = LifterGoal(
            target: .init(
                kind: LifterGoalRecord.Target.liftSet, exerciseID: "barbell-bench-press", loadLb: 210, reps: 6,
                programID: program.id), by: nil, at: Self.day(-20))
        other.id = "gol_7ZZZZZZZZZZZZZZZZZZZZZZZZZ"
        container.mainContext.insert(other)
        #expect(CheckInBuilder(context: container.mainContext).goals(of: program.id).map(\.id) == [first.id])
    }

    @Test("a finished week's check-in reads the goal against the block's start")
    func weekCheckIn() throws {
        let defaults = try freshDefaults()
        try logBench(sessions: 3, from: -24)
        let program = book.start(Self.sixWeeks, startOn: Self.day(-14), at: Self.day(-15))
        try logBench(sessions: 4, from: -13)
        book.setGoal(GoalSet(loadLb: 200, reps: 6), exerciseID: "barbell-bench-press", for: program)
        let builder = CheckInBuilder(context: container.mainContext, defaults: defaults)
        #expect(builder.weeks(of: program, at: Self.day(0)) == [2, 1])
        let checkIn = try #require(builder.checkIn(for: program, week: 2, at: Self.day(0)))
        #expect(checkIn.week == 2)
        #expect(checkIn.daysPlanned == 1)
        let line = try #require(checkIn.goals.first)
        #expect(line.goal == GoalSet(loadLb: 200, reps: 6))
        #expect(line.progress != nil)
        #expect(!checkIn.muscles.isEmpty)
    }

    @Test("reading a check-in puts its card away")
    func readCheckIn() throws {
        let defaults = try freshDefaults()
        let program = book.start(Self.sixWeeks, startOn: Self.day(-14), at: Self.day(-15))
        try logBench(sessions: 2, from: -13)
        let builder = CheckInBuilder(context: container.mainContext, defaults: defaults)
        let due = try #require(builder.due(at: Self.day(0)))
        #expect(due.programID == program.id)
        #expect(due.week == 2)
        book.markRead(due, defaults: defaults)
        #expect(builder.due(at: Self.day(0)) == nil)
    }

    @Test("only the week just finished has a suggestion, until it is answered")
    func suggestion() throws {
        let defaults = try freshDefaults()
        // Two weeks in a row with no workouts: a week more finishes the program.
        let program = book.start(Self.sixWeeks, startOn: Self.day(-14), at: Self.day(-15))
        let builder = CheckInBuilder(context: container.mainContext, defaults: defaults)
        let week = try #require(builder.checkIn(for: program, week: 2, at: Self.day(0)))
        #expect(week.suggestion?.action == .addWeek)
        #expect(week.summary == "0 of 1 workouts · 1 suggestion")
        #expect(try #require(builder.checkIn(for: program, week: 1, at: Self.day(0))).suggestion == nil)
        CheckInBuilder.setAnswered(true, on: week, defaults: defaults)
        let answered = try #require(builder.checkIn(for: program, week: 2, at: Self.day(0)))
        #expect(answered.suggestion == nil)
        #expect(answered.summary == "0 of 1 workouts")
    }

    @Test("a program stopped part of the way has only the weeks it ran")
    func stoppedWeeks() {
        let program = book.start(Self.sixWeeks, startOn: Self.day(-14), at: Self.day(-15))
        book.stop(program, at: Self.day(0))
        #expect(CheckInBuilder.weeks(of: program, at: Self.day(30)) == [3, 2, 1])
    }

    @Test("a muscle's sets change from next week, and the change log undoes it")
    func changeSets() throws {
        let program = book.start(Self.sixWeeks, startOn: Self.day(-14), at: Self.day(-15))
        let before = try #require(program.current?.plan).days.flatMap(\.prescriptions).map(\.sets).reduce(0, +)
        let entry = try #require(book.changeSets(.chest, by: 2, in: program))
        let after = try #require(program.current?.plan).days.flatMap(\.prescriptions).map(\.sets).reduce(0, +)
        #expect(after == before + 2)
        book.undo(entry)
        let undone = try #require(program.current?.plan).days.flatMap(\.prescriptions).map(\.sets).reduce(0, +)
        #expect(undone == before)
    }

    @Test("another week keeps the lighter week last")
    func addWeek() throws {
        let program = book.start(Self.sixWeeks, startOn: Self.day(-14), at: Self.day(-15))
        #expect(book.addWeek(to: program) != nil)
        let plan = try #require(program.current?.plan)
        #expect(plan.weeks == 7)
        #expect(plan.deload?.weeks == [7])
    }
}
