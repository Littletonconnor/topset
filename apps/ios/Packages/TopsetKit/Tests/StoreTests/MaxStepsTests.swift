import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("A program written in percents of a max")
struct MaxStepsTests {
    let container: ModelContainer
    let defaults: UserDefaults
    var book: ProgramBook { ProgramBook(context: container.mainContext) }
    var log: WorkoutLog { WorkoutLog(context: container.mainContext) }

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        defaults = try #require(UserDefaults(suiteName: "max-\(UUID().uuidString)"))
    }

    /// Squats on Monday, 85% for 3 in the heaviest week, lighter in weeks 4 and 8.
    static func plan(maxLb: Double? = 315) -> ProgramSpec {
        let squat = Prescription(
            slotKey: "", exerciseID: "back-squat", sets: 3, reps: WireRange(min: 3, max: 3),
            target: .percentOfE1RM(85, maxLb: maxLb), amrapLast: true)
        return ProgramSpec(
            name: "Percents", goal: "strength", weeks: 8, deload: PlanDeload(weeks: [4, 8]), ramp: true,
            days: [ProgramDay(dayKey: "", name: "Squat", weekday: .mon, prescriptions: [squat])])
    }

    fileprivate static let monday = ProgramCalendar.nextMonday(
        after: Calendar.current.date(byAdding: .day, value: -40, to: .now) ?? .now)
    /// Monday morning of a week of the program.
    fileprivate func week(_ week: Int) -> Date {
        let calendar = Calendar.current
        return calendar.date(byAdding: .hour, value: 8 + (week - 1) * 7 * 24, to: Self.monday) ?? Self.monday
    }

    /// Does the week's workout as planned, the last set at `last` reps.
    @discardableResult
    fileprivate func train(_ program: Program, week number: Int, last: Int? = nil) throws -> WorkoutResult? {
        let day = try #require(program.current?.plan.days.first)
        let workout = log.start(day, for: nil, at: week(number))
        let sets = try #require(workout.orderedExercises.first).orderedSets
        for set in sets { log.log(set, via: .row, restSeconds: 120, at: week(number)) }
        if let last { sets.last?.reps = last }
        return log.finish(workout, at: week(number).addingTimeInterval(3600))
    }

    fileprivate func due(at date: Date) -> MaxSteps? {
        MaxSteps.read(container.mainContext, at: date, defaults: defaults)
    }

    @Test("four weeks at 75, 80, 85 and 65%, in pounds the bar can hold")
    func weights() throws {
        let program = book.start(Self.plan(), startOn: Self.monday, at: week(1))
        let day = try #require(program.current?.plan.days.first)
        let opened = (1...5).map { book.opening(day, in: program, on: week($0)).day.prescriptions[0] }
        #expect(opened.map(\.target.loadLb) == [235, 250, 265, 200, 235])
        #expect(opened.map(\.reps?.min) == [5, 4, 3, 5, 5])
        #expect(opened.map(\.amrapLast) == [false, false, true, false, false])
        let picture = Self.plan().percentWeeks(of: "back-squat", in: 1, gym: .standard)
        #expect(picture.map(\.loadLb) == [235, 250, 265, 200])
        #expect(picture.map(\.pct) == [75, 80, 85, 65])
    }

    @Test("the workout knows its percent, and the summary names next week's weight")
    func workout() throws {
        let program = book.start(Self.plan(), startOn: Self.monday, at: week(1))
        let result = try #require(try train(program, week: 1))
        let lift = try #require(program.current.flatMap { _ in Self.lift(in: container.mainContext) })
        #expect(lift.percent == 75)
        #expect(lift.maxLb == 315)
        #expect(lift.targetReason == "75% of 315.")
        let next = try #require(result.nextTimes.first)
        #expect(next.loadLb == 250)
        #expect(next.isPercent)
        #expect(next.because == "80% of 315.")
    }

    private static func lift(in context: ModelContext) -> WorkoutExercise? {
        Diagnostics.attempt { try context.fetch(FetchDescriptor<WorkoutExercise>()) }?.first
    }

    @Test("every rep made: 10 lb more waits for a yes, once the four weeks are done")
    func stepsUp() throws {
        let program = book.start(Self.plan(), startOn: Self.monday, at: week(1))
        try train(program, week: 1)
        try train(program, week: 2)
        try train(program, week: 3, last: 5)
        #expect(due(at: week(3).addingTimeInterval(7200)) == nil)
        try train(program, week: 4)
        let steps = try #require(due(at: week(4).addingTimeInterval(7200)))
        #expect(MaxText.title(steps) == "Your squat max is up to 325")
        #expect(MaxText.lead(steps) == "You did 265 × 5 when the program asked for 3.")
        #expect(MaxText.detail(steps) == "1 lift goes up")
        #expect(MaxText.button(steps) == "Use these for the next 4 weeks")
        book.take(steps, at: week(4).addingTimeInterval(7200))
        #expect(program.current?.plan.maxLb(of: "back-squat") == 325)
        #expect(program.current?.summary == "Back Squat max 315 → 325 lb")
        #expect(due(at: week(5)) == nil)
        let next = try #require(program.current?.plan).percentWeeks(of: "back-squat", in: 5, gym: .standard)
        #expect(next.map(\.loadLb) == [240, 260, 275, 210])
    }

    @Test("kept as it is, it isn't asked about again")
    func kept() throws {
        let program = book.start(Self.plan(), startOn: Self.monday, at: week(1))
        for number in 1...3 { try train(program, week: number) }
        let steps = try #require(due(at: week(5)))
        steps.keepAsIs(defaults)
        #expect(due(at: week(5)) == nil)
    }

    @Test("a miss keeps the max, and a second miss at it takes 5% off")
    func misses() throws {
        let program = book.start(Self.plan(), startOn: Self.monday, at: week(1))
        for number in 1...2 { try train(program, week: number) }
        try train(program, week: 3, last: 2)
        #expect(due(at: week(5)) == nil)
        for number in 4...6 { try train(program, week: number) }
        try train(program, week: 7, last: 1)
        try train(program, week: 8)
        let steps = try #require(due(at: week(8).addingTimeInterval(7200)))
        #expect(steps.lead?.step.to == 295)
        #expect(MaxText.title(steps) == "Your squat max comes down to 295")
    }

    @Test("with no history, the first workout works up to 5 and sets the max")
    func firstWorkout() throws {
        let program = book.start(Self.plan(maxLb: nil), startOn: Self.monday, at: week(1))
        #expect(program.current?.plan.maxLb(of: "back-squat") == nil)
        let day = try #require(program.current?.plan.days.first)
        let workout = log.start(day, for: nil, at: week(1))
        let lift = try #require(workout.orderedExercises.first)
        #expect(lift.targetReason == MaxText.firstWorkout)
        #expect(lift.repRange == Bounds(min: 5, max: 5))
        for set in lift.orderedSets {
            #expect(set.reps == 5)
            set.loadLb = 225
            log.log(set, via: .row, restSeconds: 120, at: week(1))
        }
        _ = log.finish(workout, at: week(1).addingTimeInterval(3600))
        // 225 × 5 is an estimated 262: rounded down to 260.
        #expect(program.current?.plan.maxLb(of: "back-squat") == 260)
        #expect(book.nextOpening(of: "back-squat", at: week(2))?.loadLb == 205)
    }

    @Test("the percent seed has a squat, a bench and a deadlift to step up, and a press that stays")
    func seed() throws {
        DemoSeed.apply("percent", to: container.mainContext, defaults: defaults)
        let steps = try #require(due(at: .now))
        #expect(MaxText.title(steps) == "Your squat max is up to 325")
        #expect(steps.lifts.map(\.step.to) == [325, 250, 420, 145])
        #expect(steps.lifts.last.flatMap { MaxText.reason($0.step) } == "Missed a rep in week 3")
    }

    @Test("a program that starts with history takes its maxes from the last 90 days")
    func fromHistory() throws {
        let program = book.start(Self.plan(), startOn: Self.monday, at: week(1))
        for number in 1...3 { try train(program, week: number) }
        let next = book.fillingMaxes(Self.plan(maxLb: nil), at: week(4))
        #expect(next.maxLb(of: "back-squat") == 290)
        #expect(book.fillingMaxes(Self.plan(maxLb: nil), at: week(20)).maxLb(of: "back-squat") == nil)
    }
}

extension MaxStepsTests {
    @Test("finding the step stays inside its budget with a year of history")
    func budget() throws {
        DemoSeed.apply("year", to: container.mainContext, defaults: defaults)
        let program = book.start(Self.plan(), startOn: Self.monday, at: week(1))
        for number in 1...4 { try train(program, week: number) }
        let limit = try Self.budget("max_steps")
        // One untimed read first: the process's first SwiftData fetch is a launch cost.
        #expect(due(at: week(5)) != nil)
        var times: [Duration] = []
        for _ in 0..<20 {
            let clock = ContinuousClock()
            let began = clock.now
            _ = MaxSteps.read(ModelContext(container), at: week(5), defaults: defaults)
            times.append(clock.now - began)
        }
        // The fastest: the shared runner pausing the test only adds to a run; slower work slows them all.
        let fastest = try #require(times.min())
        #expect(fastest < .milliseconds(limit), "max_steps took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/StoreTests/MaxStepsTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        return try #require(budgets.first { $0["id"] as? String == id }?["limit"] as? Int)
    }
}
