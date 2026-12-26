import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Building a program up to a max day")
struct ProgramBookMaxDayTests {
    let container: ModelContainer
    let defaults: UserDefaults
    let book: ProgramBook

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        defaults = try #require(UserDefaults(suiteName: "max-day-\(UUID().uuidString)"))
        book = ProgramBook(context: container.mainContext, defaults: defaults)
    }

    static let squat = MaxDayRun.Lift(kind: .squat, exerciseID: "back-squat", maxLb: 315)
    static let bench = MaxDayRun.Lift(kind: .bench, exerciseID: "barbell-bench-press", maxLb: 245)
    static let deadlift = MaxDayRun.Lift(kind: .deadlift, exerciseID: "deadlift", maxLb: 405)

    /// Upper on Monday and Thursday, lower on Tuesday and Friday; no deadlift.
    static func upperLower(weeks: Int = 8) -> ProgramSpec {
        let day = { (name: String, on: Weekday, lifts: [(String, Double)]) in
            ProgramDay(
                dayKey: "", name: name, weekday: on,
                prescriptions: lifts.map { ProgramBookTests.slot("", $0.0, load: $0.1) })
        }
        return ProgramSpec(
            name: "Upper Lower", goal: "strength", weeks: weeks,
            days: [
                day("Upper A", .mon, [("barbell-bench-press", 185), ("barbell-row", 155)]),
                day("Lower A", .tue, [("back-squat", 245), ("leg-curl", 90)]),
                day("Upper B", .thu, [("barbell-bench-press", 185), ("lat-pulldown", 140)]),
                day("Lower B", .fri, [("back-squat", 245), ("romanian-deadlift", 225)]),
            ])
    }

    static func day(_ days: Int) -> Date { ProgramBookTests.day(days) }

    /// Six weeks from Monday to a Saturday.
    func running(_ lifts: [MaxDayRun.Lift] = [squat, bench], weeks: Int = 8) throws -> (Program, MaxDayRun) {
        let program = book.start(Self.upperLower(weeks: weeks), startOn: Self.day(0), at: Self.day(0))
        return (program, book.startMaxDay(on: Self.day(40), lifts: lifts, at: Self.day(0)))
    }

    func slots(_ name: String, week: Int, in program: Program) throws -> [SessionPlan.Slot] {
        let day = try #require(program.current?.plan.days.first { $0.name == name })
        return book.sessionPlan(day, in: program, week: week).slots
    }

    private func isOff(_ day: ProgramDay, week: Int, in program: Program) -> Bool {
        program.overrides(week: week, dayKey: day.dayKey).contains { $0.changes.contains(.skipDay) }
    }

    /// "4x5@75", "1x1@90+3x3@80".
    func work(_ id: String, on name: String, week: Int, in program: Program) throws -> String? {
        guard let slot = try slots(name, week: week, in: program).first(where: { $0.prescription.exerciseID == id })
        else { return nil }
        let pct = Int(slot.prescription.target.percent?.pct ?? 0)
        guard let lighter = slot.lighter else {
            return "\(slot.prescription.sets)x\(Int(slot.prescription.reps?.max ?? 0))@\(pct)"
        }
        return "1x1@\(pct)+\(slot.prescription.sets - 1)x\(lighter.reps)@\(Int(lighter.pct))"
    }

    @Test("the tested lift gets heavier each week on its heavy day, and lighter on its other one")
    func sixWeeks() throws {
        let (program, _) = try running()
        // Friday is 8 days before a Saturday the week before; Tuesday is the squat's lighter day.
        let heavy = try (1...5).map { try work("back-squat", on: "Lower B", week: $0, in: program) }
        #expect(heavy == ["4x5@75", "5x4@80", "4x3@85", "1x1@90+3x3@80", "1x1@94+2x2@80"])
        let light = try (1...3).map { try work("back-squat", on: "Lower A", week: $0, in: program) }
        #expect(light == ["3x5@68", "3x4@72", "3x3@77"])
        #expect(try work("back-squat", on: "Lower A", week: 6, in: program) == "2x2@70")
    }

    @Test("other lifts are left alone until week 5, then get half their sets, and none in the last week")
    func otherLifts() throws {
        let (program, _) = try running()
        let row = try (1...6).map { week in
            try slots("Upper A", week: week, in: program).first { $0.prescription.exerciseID == "barbell-row" }?
                .prescription.sets
        }
        #expect(row == [3, 3, 3, 3, 2, nil])
    }

    @Test("the two days before the day are rest days, and stopping puts the workouts back")
    func restAndStop() throws {
        let (program, run) = try running()
        let friday = try #require(program.current?.plan.days.last)
        #expect(isOff(friday, week: 6, in: program))
        book.stopMaxDay(run, at: Self.day(1))
        #expect(!isOff(friday, week: 6, in: program))
        #expect(MaxDayRun.current(defaults, at: Self.day(1)) == nil)
        #expect(try work("back-squat", on: "Lower B", week: 1, in: program) == "3x8@0")
    }

    @Test("a lift the program doesn't have opens the workout that trains the same movement")
    func addedLift() throws {
        let (program, _) = try running([Self.deadlift])
        let first = try #require(try slots("Lower B", week: 1, in: program).first)
        #expect(first.prescription.exerciseID == "deadlift")
        #expect(first.prescription.sets == 4)
    }

    @Test("a program that ends first runs on past the day, and is its own length again after stopping")
    func longer() throws {
        let (program, run) = try running(weeks: 5)
        #expect(program.current?.plan.weeks == 7)
        book.stopMaxDay(run, at: Self.day(1))
        #expect(program.current?.plan.weeks == 5)
    }

    @Test("with no program the lifts get two days a week of their own, gone when it stops")
    func noProgram() throws {
        let lifts = [Self.squat, Self.bench, Self.deadlift]
        let run = book.startMaxDay(on: Self.day(40), lifts: lifts, at: Self.day(0))
        let program = try #require(book.activeProgram())
        let days = try #require(program.current?.plan.days)
        #expect(days.map { $0.weekday } == [.wed, .sat])
        #expect(days.map { $0.prescriptions.count } == [3, 2])
        #expect(try work("deadlift", on: "Day 1", week: 3, in: program) == "4x3@85")
        book.stopMaxDay(run, at: Self.day(1))
        #expect(book.activeProgram() == nil)
    }

    @Test("moving it a week later repeats this week's weights")
    func move() throws {
        let (program, run) = try running()
        book.moveMaxDay(run, at: Self.day(9))
        #expect(MaxDayRun.current(defaults, at: Self.day(9))?.day == LocalDate.string(for: Self.day(47)))
        #expect(try work("back-squat", on: "Lower B", week: 2, in: program) == "4x5@75")
        let friday = try #require(program.current?.plan.days.last)
        #expect(!isOff(friday, week: 6, in: program))
        #expect(isOff(friday, week: 7, in: program))
    }

}

extension ProgramBookMaxDayTests {
    @Test("a tested lift on hold sits out")
    func sore() throws {
        let (program, run) = try running()
        SoreLift(id: "back-squat", spot: .knee, askAt: Self.day(7)).save(defaults)
        #expect(run.testing(defaults).map(\.exerciseID) == ["barbell-bench-press"])
        #expect(try work("barbell-bench-press", on: "Upper A", week: 1, in: program) != "3x8@0")
        #expect(book.maxDayAsk(at: Self.day(2))?.hurtID == "back-squat")
        book.keepMaxDay(run, at: Self.day(2))
        #expect(book.maxDayAsk(at: Self.day(3)) == nil)
    }

    @Test("a week with none of the lifts asks to move the day")
    func missedWeek() throws {
        _ = try running()
        #expect(book.maxDayAsk(at: Self.day(5)) == nil)
        #expect(book.maxDayAsk(at: Self.day(10)) != nil)
        let workout = Workout(name: "Lower A", startedAt: Self.day(8))
        workout.status = .completed
        container.mainContext.insert(workout)
        let squat = WorkoutExercise(
            exercise: try #require(Catalog.exercise("back-squat")), position: 1,
            plan: PrescriptionInput(sets: 1, reps: Bounds(min: 5, max: 5), rpe: nil, target: .rpe), targetLoadLb: 235,
            lastTime: nil)
        container.mainContext.insert(squat)
        squat.workout = workout
        #expect(book.maxDayAsk(at: Self.day(10)) == nil)
    }

    @Test("the week after is easy, then the lift opens from its new max")
    func weekAfter() throws {
        let (program, started) = try running()
        var run = started
        run.isDone = true
        run.lifts[0].bestLb = 325
        run.save(defaults)
        let easy = try #require(try slots("Lower A", week: 7, in: program).first)
        #expect(easy.prescription.sets == 2)
        let back = try #require(try slots("Lower A", week: 8, in: program).first)
        #expect(back.prescription.sets == 3)
    }

    @Test("the first workout is the first one with a tested lift")
    func first() throws {
        let (_, run) = try running([Self.squat])
        let first = try #require(book.firstWorkout(of: run, at: Self.day(0)))
        #expect(Calendar.current.isDate(first, inSameDayAs: Self.day(1)))
    }

    @Test("with no program, the first workout is the first of the two days the build-up makes")
    func firstOnItsOwn() throws {
        let run = MaxDayRun(day: Self.day(41), startedOn: Self.day(0), lifts: [Self.squat])
        let first = try #require(book.firstWorkout(of: run, at: Self.day(0)))
        #expect(run.daysOut(on: first) == 38)
        book.startMaxDay(on: Self.day(41), lifts: [Self.squat], at: Self.day(0))
        let started = try #require(book.firstWorkout(of: run, at: Self.day(0)))
        #expect(Calendar.current.isDate(started, inSameDayAs: first))
    }
}
