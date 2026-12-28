import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

/// `plan` trains Wednesdays for 8 weeks; here week 1 starts Monday 5 October 2026 and week 8 ends 29 November.
extension ProgramBookTests {
    private func noon(_ text: String) throws -> Date {
        try #require(LocalDate.date(from: text)).addingTimeInterval(12 * 3_600)
    }

    /// The program with a workout done on each of these days, in a book that remembers answers of its own.
    private func away(after days: [String], plan: ProgramSpec = plan) throws -> (ProgramBook, Program) {
        let defaults = try #require(UserDefaults(suiteName: "timeOff-\(UUID().uuidString)"))
        let book = ProgramBook(context: container.mainContext, defaults: defaults)
        let program = book.start(plan, startOn: try noon("2026-10-05"))
        for date in days {
            let workout = Workout(name: "Push A", startedAt: try noon(date))
            workout.programID = program.id
            workout.dayKey = "push-a"
            workout.status = .completed
            container.mainContext.insert(workout)
        }
        return (book, program)
    }

    @Test("ten days off with a week missed asks which week to go on from, and when each one ends")
    func timeOffAsks() throws {
        let (book, program) = try away(after: ["2026-10-07", "2026-10-16"])
        let ask = try #require(book.timeOff(of: program, at: try noon("2026-10-26")))
        #expect(ask.week == 3)
        #expect(ask.now == 4)
        #expect(ask.done == [1, 1, 0, 0, 0, 0, 0, 0])
        #expect(!ask.isUnfinished)
        #expect(LocalDate.string(for: ask.ends) == "2026-11-29")
        #expect(LocalDate.string(for: ask.endsPickedUp) == "2026-12-06")
    }

    @Test("nothing is asked in the first week off, when no week was missed, or from two weeks on")
    func timeOffQuiet() throws {
        let (book, program) = try away(after: ["2026-10-07", "2026-10-16"])
        #expect(try book.timeOff(of: program, at: noon("2026-10-23")) == nil)
        // Nine days on, still in the week after the last one done.
        #expect(try book.timeOff(of: program, at: noon("2026-10-25")) == nil)
        #expect(try book.timeOff(of: program, at: noon("2026-10-30")) == nil)
        #expect(try book.layoff(of: program, at: noon("2026-10-30")) != nil)
    }

    @Test("picking up starts that week today and isn't asked twice; Undo asks again")
    func timeOffPickUp() throws {
        let (book, program) = try away(after: ["2026-10-07", "2026-10-16"])
        let today = try noon("2026-10-26")
        let ask = try #require(book.timeOff(of: program, at: today))
        book.pickUp(program, after: ask, on: today)
        #expect(program.calendar?.week(of: today) == 3)
        #expect(program.calendar.map { $0.lastDate(week: 8) } == Calendar.current.startOfDay(for: ask.endsPickedUp))
        #expect(book.timeOff(of: program, at: today) == nil)
        book.undoPickUp(program, on: today)
        #expect(program.calendar?.week(of: today) == 4)
        #expect(book.timeOff(of: program, at: today) == ask)
    }

    @Test("going on keeps the dates and isn't asked about this break again; the next break is")
    func timeOffGoOn() throws {
        let (book, program) = try away(after: ["2026-10-07", "2026-10-16"])
        let today = try noon("2026-10-26")
        let ask = book.timeOff(of: program, at: today)
        book.goOn(program)
        #expect(book.timeOff(of: program, at: today) == nil)
        #expect(try book.timeOff(of: program, at: noon("2026-10-27")) == nil)
        #expect(program.resumes.isEmpty)
        book.undoGoOn()
        #expect(book.timeOff(of: program, at: today) == ask)
        book.goOn(program)
        let workout = Workout(name: "Push A", startedAt: try noon("2026-10-28"))
        workout.programID = program.id
        workout.dayKey = "push-a"
        workout.status = .completed
        container.mainContext.insert(workout)
        #expect(try book.timeOff(of: program, at: noon("2026-11-09"))?.week == 5)
    }

    /// `plan` with a second workout on Fridays, so one workout leaves a week half done.
    private func twoDays(weeks: Int = 8) throws -> ProgramSpec {
        var plan = Self.plan
        var second = try #require(plan.days.first)
        second.dayKey = "push-b"
        second.name = "Push B"
        second.weekday = .fri
        plan.days.append(second)
        plan.weeks = weeks
        return plan
    }

    @Test("a week left half done is the one to pick up")
    func timeOffUnfinished() throws {
        let (book, program) = try away(after: ["2026-10-16"], plan: twoDays())
        let ask = try #require(book.timeOff(of: program, at: try noon("2026-10-26")))
        #expect(ask.week == 2)
        #expect(ask.isUnfinished)
    }

    @Test("past the last week there is no week to go on to, and missing only that week ends the program")
    func timeOffAtTheEnd() throws {
        let (book, program) = try away(after: ["2026-10-16"], plan: twoDays(weeks: 3))
        let ask = try #require(book.timeOff(of: program, at: try noon("2026-10-26")))
        #expect(ask.week == 2)
        #expect(ask.now == nil)
        let (full, done) = try away(after: ["2026-11-20"])
        #expect(try full.timeOff(of: done, at: noon("2026-11-30")) == nil)
    }
}
