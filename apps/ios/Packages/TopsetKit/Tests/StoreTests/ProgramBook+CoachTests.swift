import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

extension ProgramBookTests {
    /// Six weeks with bench twice a week and nothing else for the chest.
    private static var benchOnly: ProgramSpec {
        var plan = sixWeeks
        plan.days = [
            ProgramDay(
                dayKey: "", name: "Upper A", weekday: .tue,
                prescriptions: [slot("", "barbell-bench-press", load: 185), slot("", "barbell-row", load: 155)]),
            ProgramDay(
                dayKey: "", name: "Upper B", weekday: .fri,
                prescriptions: [slot("", "barbell-bench-press", load: 185), slot("", "lat-pulldown", load: 120)]),
        ]
        return plan
    }

    /// Bench at the same weight and reps twice a week for four weeks, `gap` seconds from set to set.
    private func benchStuck(rpe: Double = 9, gap: TimeInterval = 200) throws {
        let log = WorkoutLog(context: container.mainContext)
        for day in [-27, -24, -20, -17, -13, -10, -6, -3] {
            let date = Self.day(day)
            let workout = log.start(at: date)
            workout.programID = book.activeProgram()?.id
            let entry = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
            for (index, set) in entry.orderedSets.filter({ $0.type != .warmup }).enumerated() {
                log.update(set, loadLb: 195, reps: 6)
                log.log(set, via: .row, restSeconds: 0, at: date.addingTimeInterval(Double(index) * gap))
                log.rate(set, rpe: rpe)
            }
            _ = log.finish(workout, at: date.addingTimeInterval(3_600))
        }
    }

    private func review(_ defaults: UserDefaults) throws -> WeeklyCheckIn {
        try #require(CheckInBuilder(context: container.mainContext, defaults: defaults).latest(at: Self.day(0)))
    }

    @Test("hard, rested sets that stay stuck need more of them, and one tap adds a lift that Undo takes away")
    func coachMoreSets() throws {
        let defaults = try freshDefaults()
        let program = book.start(Self.benchOnly, startOn: Self.day(-21), at: Self.day(-22))
        try benchStuck()
        let week = try review(defaults)
        let advice = try #require(week.advice)
        #expect(advice.answer.kind == .moreSets)
        #expect(advice.answer.from == 6)
        #expect(advice.answer.set == GoalSet(loadLb: 195, reps: 6))
        #expect(advice.answer.cleared.left == 1)
        #expect(try #require(advice.answer.cleared.restS) >= 180)
        #expect(week.suggestion == nil)
        #expect(CoachText.title(advice.answer) == "Your chest needs more sets")

        // Opened without an answer, its row leaves Today and the page still has it.
        book.markRead(week, defaults: defaults)
        #expect(CheckInBuilder(context: container.mainContext, defaults: defaults).due(at: Self.day(0)) == nil)
        #expect(try review(defaults).advice == advice)

        #expect(book.take(advice, from: week, defaults: defaults, at: Self.day(0)))
        let plan = try #require(program.current?.plan)
        #expect(plan.days.map(\.prescriptions.count).reduce(0, +) == 5)
        let builder = CheckInBuilder(context: container.mainContext, defaults: defaults)
        #expect(builder.due(at: Self.day(0)) == nil)
        let taken = try #require(book.fixTaken(programID: program.id, week: 3, defaults: defaults))
        #expect(taken.advice == advice)
        #expect(CoachText.done(taken).detail?.contains("7") == true)
        #expect(book.canUndo(taken))

        book.undo(taken, defaults: defaults, at: Self.day(0))
        #expect(program.current?.plan.days.map(\.prescriptions.count) == [2, 2])
        #expect(book.fixTaken(programID: program.id, week: 3, defaults: defaults) == nil)
        #expect(try review(defaults).advice == advice)
    }

    @Test("a fix the program has outgrown changes nothing, and Today works the week out again")
    func coachOutdated() throws {
        let defaults = try freshDefaults()
        let program = book.start(Self.benchOnly, startOn: Self.day(-21), at: Self.day(-22))
        try benchStuck()
        let week = try review(defaults)
        var advice = try #require(week.advice)
        advice.fix.changes = [.removeExercise(slotKey: "gone")]
        #expect(!book.take(advice, from: week, defaults: defaults, at: Self.day(0)))
        #expect(program.current?.plan.days.map(\.prescriptions.count) == [2, 2])
        #expect(defaults.double(forKey: CheckInBuilder.openedAtKey) == Self.day(0).timeIntervalSince1970)
        #expect(try review(defaults).advice != nil)
    }

    @Test("easy sets ask for more effort before more sets")
    func coachRulesOut() throws {
        var plan = Self.benchOnly
        for day in plan.days.indices { plan.days[day].prescriptions[0].rpe = nil }
        _ = book.start(plan, startOn: Self.day(-21), at: Self.day(-22))
        try benchStuck(rpe: 6)
        #expect(try review(try freshDefaults()).advice?.answer.kind == .stoppingEarly)
    }

    @Test("short rests on a stuck lift ask for longer ones")
    func coachShortRest() throws {
        _ = book.start(Self.benchOnly, startOn: Self.day(-21), at: Self.day(-22))
        try benchStuck(gap: 100)
        let advice = try #require(try review(try freshDefaults()).advice)
        #expect(advice.answer.kind == .shortRest)
        #expect(advice.answer.from == 80)
    }

    @Test("weight falling on a lifter who wants muscle never brings up more sets, and a goal to lose holds the lifts")
    func coachWeightFalling() throws {
        let defaults = try freshDefaults()
        let program = book.start(Self.benchOnly, startOn: Self.day(-21), at: Self.day(-22))
        try benchStuck()
        for (day, weight) in [(-30, 184.0), (-29, 184.0), (-2, 180.0), (-1, 180.0)] {
            let date = Self.day(day)
            let record = MetricRecord(
                type: .bodyweightLb, value: weight, measuredAt: date, localDate: LocalDate.string(for: date),
                deleted: false)
            container.mainContext.insert(BodyMetric(record))
        }
        #expect(try review(defaults).advice == nil)
        // Losing on purpose holds the lifts trained on both sides of the start.
        let goal = try #require(
            WeightGoal.start(.lose, in: container.mainContext, defaults: defaults, at: Self.day(0)))
        #expect(goal.startLb == 180)
        let plan = try #require(program.current?.plan)
        let earlier = WeightGoal(.lose, startLb: 184, advanced: false, at: Self.day(-15))
        let held = HeldLift.lifts(in: plan, goal: earlier, context: container.mainContext, at: Self.day(0))
        #expect(held.map(\.id) == ["barbell-bench-press"])
        #expect(held.first?.isHeld == true)
        #expect(held.first?.detail == "195 × 6, same as when you started")
    }

    @Test("a fix an earlier version gave is left out, and what was turned down is kept")
    func coachOlderMemory() throws {
        let defaults = try freshDefaults()
        let older = """
            {"turnedDown":{"p|new_lift:deadlift":2},"gainingAt":700000000,"taken":[{"programID":"p","week":3,
            "at":700000000,"entryIDs":[],"advice":{"fix":{"step":{"gainWeight":{}},"changes":[],"days":[],"minutes":0},
            "answer":{"kind":"losing_weight","key":"losing_weight","cleared":{}}}}]}
            """
        defaults.set(Data(older.utf8), forKey: CoachMemory.key)
        let memory = CoachMemory.read(defaults)
        #expect(memory.taken.isEmpty)
        #expect(memory.declined(programID: "p", at: Self.day(0)) == ["new_lift:deadlift"])
    }

    @Test("an answer turned down twice stays away, and a week too early has none")
    func coachTurnedDown() throws {
        let defaults = try freshDefaults()
        let program = book.start(Self.benchOnly, startOn: Self.day(-21), at: Self.day(-22))
        try benchStuck()
        let builder = CheckInBuilder(context: container.mainContext, defaults: defaults)
        #expect(try #require(builder.checkIn(for: program, week: 2, at: Self.day(-7))).advice == nil)
        for _ in 0..<2 {
            let week = try #require(builder.checkIn(for: program, week: 3, at: Self.day(0)))
            book.turnDown(try #require(week.advice), from: week, defaults: defaults, at: Self.day(0))
            #expect(builder.due(at: Self.day(0)) == nil)
            CheckInBuilder.setAnswered(false, on: week, defaults: defaults)
        }
        #expect(try #require(builder.checkIn(for: program, week: 3, at: Self.day(0))).advice == nil)
    }

    @Test("a limit names the lifts it points away from, and only those")
    func coachLimit() {
        let limits = CheckInBuilder.limits(
            [TrainingLimit(area: "Low back", note: "No heavy hinging")], in: DemoSeed.claudeProgram)
        #expect(limits.map(\.exerciseId) == ["romanian-deadlift", "deadlift"])
        #expect(CheckInBuilder.limits([TrainingLimit(area: "Left shoulder", note: "Sore")], in: Self.benchOnly).isEmpty)
    }
}
