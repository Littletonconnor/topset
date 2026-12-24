import Contracts
import Foundation
import Store
import SwiftData
import Testing

/// `plan` trains Wednesdays for 8 weeks; here week 1 starts Monday 5 October 2026.
extension ProgramBookTests {
    private func day(_ text: String) throws -> Date {
        try #require(LocalDate.date(from: text)).addingTimeInterval(12 * 3_600)
    }

    /// The program with a workout done on each of these days.
    private func trained(on days: [String]) throws -> Program {
        let program = book.start(Self.plan, startOn: try day("2026-10-05"))
        for date in days {
            let workout = Workout(name: "Push A", startedAt: try day(date))
            workout.programID = program.id
            workout.dayKey = "push-a"
            workout.status = .completed
            container.mainContext.insert(workout)
        }
        return program
    }

    @Test("two weeks away and the program waits at the week after the last one finished")
    func layoffWaits() throws {
        let program = try trained(on: ["2026-10-07", "2026-10-14"])
        let (before, after) = (try day("2026-10-27"), try day("2026-10-28"))
        #expect(book.layoff(of: program, at: before) == nil)
        #expect(book.layoff(of: program, at: after) == Layoff(week: 3, of: 8))
    }

    @Test("a week left half done is the one to pick up, and a long break starts lighter")
    func layoffUnfinishedWeek() throws {
        let program = try trained(on: ["2026-10-07"])
        let back = try day("2026-11-20")
        let layoff = try #require(book.layoff(of: program, at: back))
        #expect(layoff.week == 2)
        #expect(layoff.isLighter)
    }

    @Test("picking it up starts that week today, and nothing is offered twice")
    func layoffPickUp() throws {
        let program = try trained(on: ["2026-10-07", "2026-10-14"])
        let back = try day("2026-11-05")
        book.pickUp(program, on: back)
        #expect(program.calendar?.week(of: back) == 3)
        #expect(book.layoff(of: program, at: back) == nil)
        #expect(program.status == .active)
        book.pickUp(program, on: back)
        #expect(program.resumes.count == 1)
    }

    @Test("a program with every week done isn't waiting for anyone")
    func layoffAfterTheEnd() throws {
        let program = try trained(on: ["2026-11-25"])
        let later = try day("2026-12-20")
        #expect(book.layoff(of: program, at: later) == nil)
    }
}
