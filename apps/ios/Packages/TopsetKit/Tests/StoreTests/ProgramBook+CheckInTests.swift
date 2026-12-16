import Contracts
import Foundation
import Store
import SwiftData
import Testing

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
        #expect(checkIn.block == 1)
        #expect(checkIn.next == 2)
        #expect(checkIn.weeks == 6)
        #expect(checkIn.lighterLastWeek)
        #expect(Calendar.current.isDate(checkIn.endsOn, inSameDayAs: Self.day(6)))
        #expect(Calendar.current.isDate(checkIn.startsOn, inSameDayAs: Self.day(7)))
        #expect(checkIn.summary == "Build · 6 weeks · deload in week 6")

        // Another program: a run of blocks under one name would have its check-in.
        var short = Self.plan
        short.name = "Full body"
        short.weeks = 2
        short.deload = nil
        _ = book.start(short, startOn: Self.day(-7))
        #expect(book.blockCheckIn(at: Self.day(2), defaults: defaults) == nil)
    }

    @Test("answering the check-in puts its card away")
    func answerHides() throws {
        let defaults = try freshDefaults()
        _ = book.start(Self.sixWeeks, startOn: Self.day(-35))
        let checkIn = try #require(book.blockCheckIn(at: Self.day(2), defaults: defaults))
        book.answer(checkIn, off: [], defaults: defaults)
        #expect(book.blockCheckIn(at: Self.day(2), defaults: defaults) == nil)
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
        // In the new block's last week, its check-in counts the run before it.
        let checkIn = try #require(book.blockCheckIn(at: Self.day(37), defaults: defaults))
        #expect(checkIn.block == 2)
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
}
