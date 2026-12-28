import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("A 5/3/1 day as one squat")
struct WorkoutExerciseBySetTests {
    let container: ModelContainer
    let defaults: UserDefaults
    var book: ProgramBook { ProgramBook(context: container.mainContext) }
    var log: WorkoutLog { WorkoutLog(context: container.mainContext) }

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        defaults = try #require(UserDefaults(suiteName: "by-set-\(UUID().uuidString)"))
    }

    nonisolated private static func sets(_ rows: [(pct: Double, reps: Double)]) -> [SetDose] {
        rows.map { SetDose(reps: WireRange(min: $0.reps, max: $0.reps), pct: $0.pct) }
    }

    /// Three weeks of 5/3/1 off a 315 max, then an easy week.
    nonisolated static func plan(maxLb: Double? = 315) -> ProgramSpec {
        let squat = Prescription(
            slotKey: "", exerciseID: "back-squat", sets: 3, reps: WireRange(min: 5, max: 5),
            target: .percentOfE1RM(85, maxLb: maxLb), amrapLast: true,
            bySet: sets([(65, 5), (75, 5), (85, 5)]),
            byWeek: [
                WeekDose(week: 2, bySet: sets([(70, 3), (80, 3), (90, 3)])),
                WeekDose(week: 3, bySet: sets([(75, 5), (85, 3), (95, 1)])),
                WeekDose(week: 4, lastSet: .prescribed, bySet: sets([(40, 5), (50, 5), (60, 5)])),
            ])
        return ProgramSpec(
            name: "5/3/1", goal: "strength", weeks: 4,
            days: [ProgramDay(dayKey: "", name: "Squat", weekday: .mon, prescriptions: [squat])])
    }

    /// The same three sets in pounds.
    private static func pounds() -> ProgramSpec {
        var plan = plan()
        var squat = plan.days[0].prescriptions[0]
        squat.byWeek = []
        squat.amrapLast = false
        squat.target = .load(lb: 265)
        squat.bySet = [200, 235, 265].map { SetDose(reps: WireRange(min: 5, max: 5), loadLb: $0) }
        plan.days[0].prescriptions = [squat]
        return plan
    }

    private static let monday = ProgramCalendar.nextMonday(
        after: Calendar.current.date(byAdding: .day, value: -40, to: .now) ?? .now)

    private func week(_ week: Int) -> Date {
        Calendar.current.date(byAdding: .hour, value: 8 + (week - 1) * 7 * 24, to: Self.monday) ?? Self.monday
    }

    private func open(_ program: Program, week number: Int) throws -> (workout: Workout, lift: WorkoutExercise) {
        let day = try #require(program.current?.plan.days.first)
        let workout = log.start(day, for: nil, at: week(number))
        #expect(workout.exercises.count == 1)
        return (workout, try #require(workout.orderedExercises.first))
    }

    /// Logs the first `count` sets of the week's workout, the last of them at `last` reps.
    @discardableResult
    private func train(_ program: Program, week number: Int, count: Int = 3, last: Int? = nil) throws -> WorkoutResult?
    {
        let (workout, lift) = try open(program, week: number)
        let sets = lift.orderedSets.prefix(count)
        if let last { sets.last?.reps = last }
        for set in sets { log.log(set, via: .row, restSeconds: 180, at: week(number)) }
        return log.finish(workout, at: week(number).addingTimeInterval(3600))
    }

    @Test("the day opens as one squat with three weights, and each week with its own")
    func opens() throws {
        let program = book.start(Self.plan(), startOn: Self.monday, at: week(1))
        let (_, lift) = try open(program, week: 1)
        #expect(lift.orderedSets.map(\.loadLb) == [200, 235, 265])
        #expect(lift.orderedSets.map(\.reps) == [5, 5, 5])
        #expect(lift.orderedSets.map(\.goesPastReps) == [false, false, true])
        #expect(lift.planText == "200 × 5, 235 × 5, 265 × 5+")
        let day = try #require(program.current?.plan.days.first)
        let shown = (1...4).map {
            PlanText.line(book.opening(day, in: program, on: week($0)).day.prescriptions[0])
        }
        #expect(
            shown == [
                "200 × 5, 235 × 5, 265 × 5+", "220 × 3, 250 × 3, 280 × 3+", "235 × 5, 265 × 3, 295 × 1+",
                "125 × 5, 155 × 5, 185 × 5",
            ])
    }

    @Test("logged as one lift, next week's weight follows the program, and the lighter sets aren't misses")
    func logs() throws {
        let program = book.start(Self.plan(), startOn: Self.monday, at: week(1))
        let result = try #require(try train(program, week: 1, last: 8))
        #expect(result.nextTimes.count == 1)
        #expect(result.nextTimes.first?.loadLb == 280)
        try train(program, week: 2)
        try train(program, week: 3, last: 3)
        try train(program, week: 4)
        let steps = try #require(MaxSteps.read(container.mainContext, at: week(5), defaults: defaults))
        #expect(steps.lifts.first?.step.reason == .made)
        #expect(steps.lifts.first?.step.to == 325)
    }

    @Test("stopping before the heaviest set says nothing about the max")
    func stopsEarly() throws {
        let program = book.start(Self.plan(), startOn: Self.monday, at: week(1))
        try train(program, week: 1)
        try train(program, week: 2)
        try train(program, week: 3, count: 2)
        try train(program, week: 4)
        #expect(MaxSteps.read(container.mainContext, at: week(5), defaults: defaults) == nil)
    }

    @Test("in pounds, every rep of the heaviest set moves all three up")
    func pounds() throws {
        let program = book.start(Self.pounds(), startOn: Self.monday, at: week(1))
        let result = try #require(try train(program, week: 1))
        let next = try #require(result.nextTimes.first?.loadLb)
        #expect(next > 265)
        let (_, lift) = try open(program, week: 2)
        let up = next - 265
        #expect(lift.orderedSets.map(\.loadLb) == [200 + up, 235 + up, 265 + up])
    }

    @Test("in pounds, leaving out the heaviest set never brings its weight down")
    func poundsStopsEarly() throws {
        let program = book.start(Self.pounds(), startOn: Self.monday, at: week(1))
        try train(program, week: 1, count: 2)
        let (_, lift) = try open(program, week: 2)
        #expect(lift.orderedSets.map(\.loadLb) == [200, 235, 265])
    }

    @Test("with no max yet, the first workout works up to a hard set of 5")
    func findsMax() throws {
        let program = book.start(Self.plan(maxLb: nil), startOn: Self.monday, at: week(1))
        let (_, lift) = try open(program, week: 1)
        #expect(!lift.isSetBySet)
        #expect(lift.targetReason == MaxText.firstWorkout)
    }

    @Test("a week's own weight moves the lighter sets by the same share")
    func weekLoad() throws {
        let program = book.start(Self.plan(), startOn: Self.monday, at: week(1))
        let (workout, lift) = try open(program, week: 1)
        log.apply([.setLoad(slotKey: lift.slotKey ?? "", loadLb: 225)], to: workout)
        #expect(lift.orderedSets.map(\.loadLb) == [170, 200, 225])
    }

    @Test("an easy day keeps the heaviest sets")
    func easyDay() throws {
        let program = book.start(Self.plan(), startOn: Self.monday, at: week(1))
        let day = try #require(program.current?.plan.days.first)
        let workout = log.start(day, for: nil, at: week(1), size: .init(sets: .two))
        #expect(workout.orderedExercises.first?.orderedSets.map(\.loadLb) == [235, 265])
    }

    @Test("an edit sent to the program keeps every set")
    func edit() throws {
        let plan = Self.plan()
        var squat = plan.days[0].prescriptions[0]
        squat.slotKey = "squat.1"
        let edited = squat
        var keyed = plan
        keyed.days[0].prescriptions = [squat]
        #expect(try keyed.applying([ProgramBook.update(edited)]) == keyed)
        #expect(squat.withSets(2).bySet == Self.sets([(75, 5), (85, 5)]))
        #expect(squat.withSets(1).bySet.isEmpty)
    }
}
