import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

extension ProgramBookTests {
    /// Six weeks, the last one lighter.
    static var sixWeeks: ProgramSpec {
        var plan = plan
        plan.weeks = 6
        plan.deload = PlanDeload(weeks: [6])
        return plan
    }

    func freshDefaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: "check-in-\(UUID().uuidString)"))
    }

    /// A finished workout on the program's first day, at `date`.
    func logWorkout(on program: Program, at date: Date) {
        let workout = Workout(name: "Push A", startedAt: date)
        workout.programID = program.id
        workout.dayKey = program.current?.plan.days.first?.dayKey
        workout.status = .completed
        container.mainContext.insert(workout)
    }

    @Test("the check-in shows in a block's last week, not before, and not for a short block")
    func checkInLastWeek() throws {
        let defaults = try freshDefaults()
        let program = book.start(Self.sixWeeks, startOn: Self.day(-35))
        #expect(book.blockCheckIn(at: Self.day(-3), defaults: defaults) == nil)
        let checkIn = try #require(book.blockCheckIn(at: Self.day(2), defaults: defaults))
        #expect(checkIn.programID == program.id)
        #expect(checkIn.programName == program.name)
        #expect(checkIn.weeks == 6)
        #expect(!checkIn.isTest)
        #expect(Calendar.current.isDate(checkIn.endsOn, inSameDayAs: Self.day(6)))
        #expect(Calendar.current.isDate(checkIn.startsOn, inSameDayAs: Self.day(7)))

        // Another program: a run of blocks under one name would have its check-in.
        var short = Self.plan
        short.name = "Full body"
        short.weeks = 2
        short.deload = nil
        _ = book.start(short, startOn: Self.day(-7))
        #expect(book.blockCheckIn(at: Self.day(2), defaults: defaults) == nil)
    }

    @Test("days trained count each week's lifting workouts, never past the days planned")
    func daysTrained() throws {
        let program = book.start(Self.sixWeeks, startOn: Self.day(-14))
        let plan = try #require(program.current?.plan)
        let schedule = try #require(program.calendar)
        let squat = try #require(Catalog.exercise("back-squat"))
        for day in -14 ... -8 { logLift(squat, at: Self.day(day)) }
        logLift(squat, at: Self.day(-6))
        // No lift in it, so it doesn't count.
        logWorkout(on: program, at: Self.day(1))
        let builder = CheckInBuilder(context: container.mainContext)
        let trained = builder.daysTrained(plan: plan, schedule: schedule, through: 6)
        #expect(trained == [1: plan.days.count, 2: 1])
    }

    /// A finished workout with one lift in it, on no program.
    private func logLift(_ lift: CatalogExercise, at date: Date) {
        let workout = Workout(name: "Quick", startedAt: date)
        workout.status = .completed
        container.mainContext.insert(workout)
        let entry = WorkoutExercise(
            exercise: lift, position: 1, plan: PrescriptionInput(sets: 3, reps: nil, rpe: nil, target: .rpe),
            targetLoadLb: nil, lastTime: nil)
        entry.workout = workout
        container.mainContext.insert(entry)
    }

    @Test("answering the check-in puts its card away")
    func answerHides() throws {
        let defaults = try freshDefaults()
        _ = book.start(Self.sixWeeks, startOn: Self.day(-35))
        let checkIn = try #require(book.blockCheckIn(at: Self.day(2), defaults: defaults))
        book.answer(checkIn, off: [], defaults: defaults)
        #expect(book.blockCheckIn(at: Self.day(2), defaults: defaults) == nil)
        #expect(book.answer(to: checkIn, defaults: defaults) == [])
    }

    @Test("the last week asks what's next and says what each lift came to; the week before it doesn't")
    func whatsNext() throws {
        let defaults = try freshDefaults()
        let program = book.start(Self.sixWeeks, startOn: Self.day(-35), at: Self.day(-36))
        try logBench(sessions: 4, from: -34)
        let builder = CheckInBuilder(context: container.mainContext, defaults: defaults)
        let due = try #require(builder.due(at: Self.day(2)))
        #expect(due.week == 6)
        #expect(due.asksWhatsNext)
        let bench = try #require(due.results.first)
        #expect(bench.exerciseID == "barbell-bench-press")
        #expect(bench.isUp)
        #expect(bench.goal == nil)
        // The last week over, it is a week like any other.
        let over = try #require(builder.checkIn(for: program, week: 6, at: Self.day(8)))
        #expect(!over.asksWhatsNext)
        #expect(over.suggestion == nil)
    }

    @Test("once the block ends, the next one starts the day after with the same plan, as block 2")
    func nextBlockStarts() throws {
        let defaults = try freshDefaults()
        let first = book.start(Self.sixWeeks, startOn: Self.day(-42), at: Self.day(-43))
        logWorkout(on: first, at: Self.day(-5))
        #expect(book.startNextBlock(at: Self.day(-3), defaults: defaults) == nil)
        let next = try #require(book.startNextBlock(at: Self.day(1), defaults: defaults))
        #expect(next.id != first.id)
        #expect(next.name == first.name)
        #expect(next.startedOn == LocalDate.string(for: Self.day(0)))
        #expect(
            next.current?.plan.days.map(\.prescriptions.count) == first.current?.plan.days.map(\.prescriptions.count))
        #expect(book.activeProgram()?.id == next.id)
        #expect(first.status == .inactive)
        #expect(book.startNextBlock(at: Self.day(1), defaults: defaults) == nil)
        #expect(BlockReviewer(context: container.mainContext).blockNumber(of: next) == 2)
    }

    @Test("a block nobody trained in lately ends without starting another")
    func noNextBlockWhenAway() throws {
        let defaults = try freshDefaults()
        let program = book.start(Self.sixWeeks, startOn: Self.day(-42))
        logWorkout(on: program, at: Self.day(-30))
        #expect(book.startNextBlock(at: Self.day(1), defaults: defaults) == nil)
        #expect(book.activeProgram()?.id == program.id)
    }

    @Test("a block that ended a week or more ago starts the next one today")
    func lateNextBlock() throws {
        let defaults = try freshDefaults()
        let program = book.start(Self.sixWeeks, startOn: Self.day(-49))
        logWorkout(on: program, at: Self.day(-9))
        let next = try #require(book.startNextBlock(at: Self.day(2), defaults: defaults))
        #expect(next.startedOn == LocalDate.string(for: Self.day(2)))
    }

    @Test("the block review fits its budget")
    func reviewBudget() throws {
        let lifts = [
            ["barbell-bench-press", "incline-dumbbell-bench-press", "barbell-row", "dumbbell-lateral-raise"],
            ["back-squat", "romanian-deadlift", "lat-pulldown", "leg-extension"],
        ]
        var plan = Self.sixWeeks
        plan.days = lifts.enumerated().map { index, ids in
            ProgramDay(
                dayKey: "", name: index == 0 ? "Upper" : "Lower", weekday: index == 0 ? .mon : .thu,
                prescriptions: ids.map { Self.slot("", $0, load: 100) })
        }
        let program = book.start(plan, startOn: Self.day(-35), at: Self.day(-36))
        let log = WorkoutLog(context: container.mainContext)
        for session in 0..<18 {
            let date = Self.day(-38 + session * 2)
            let workout = log.start(at: date)
            for id in lifts[session % 2] {
                let entry = log.add(try #require(Catalog.exercise(id)), to: workout, for: nil)
                for set in entry.orderedSets where set.type != .warmup {
                    log.update(set, loadLb: 100 + Double(session / 2) * 5, reps: 8)
                    log.log(set, via: .row, restSeconds: 0, at: date)
                    log.rate(set, rpe: 8)
                }
            }
            _ = log.finish(workout, at: date)
        }
        let calendar = Calendar.current
        let reviewer = BlockReviewer(context: container.mainContext)
        _ = reviewer.checkIn(for: program, at: Self.day(2), calendar: calendar)
        let clock = ContinuousClock()
        let times = (0..<5).map { _ in
            clock.measure { _ = reviewer.checkIn(for: program, at: Self.day(2), calendar: calendar) }
        }
        let fastest = try #require(times.min())
        let limit = try Self.budget("block_check_in")
        #expect(fastest < .milliseconds(limit), "block_check_in took \(fastest), budget \(limit) ms")

    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/StoreTests/ProgramBook+CheckInTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        let limit = budgets.first { $0["id"] as? String == id }?["limit"] as? Int
        return try #require(limit)
    }
}
