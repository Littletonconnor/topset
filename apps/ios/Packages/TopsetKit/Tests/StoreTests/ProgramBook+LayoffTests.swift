import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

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

    @Test("a program started and never trained waits too, with nothing to come back to")
    func layoffNeverTrained() throws {
        let layoff = try #require(book.layoff(of: try trained(on: []), at: try day("2026-10-20")))
        #expect(layoff.week == 1)
        #expect(layoff.isFirst)
        let trained = try trained(on: ["2026-10-07"])
        #expect(try book.layoff(of: trained, at: day("2026-10-28"))?.isFirst == false)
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

    @Test("after a long break an easy week comes first, and the program goes on from the week it stopped at")
    func layoffEasyWeek() throws {
        let program = try trained(on: ["2026-10-07", "2026-10-14"])
        let back = try day("2026-11-20")
        book.pickUp(program, on: back)
        let calendar = try #require(program.calendar)
        #expect(calendar.isEasy(week: calendar.week(of: back)))
        #expect(calendar.week(of: try day("2026-11-27")) == 3)
        #expect(!calendar.isEasy(week: 3))
    }

    @Test("the first workout back opens and starts with two sets of each lift, or all of them when asked")
    func layoffFirstWorkout() throws {
        let program = try trained(on: ["2026-10-07", "2026-10-14"])
        let back = try day("2026-11-05")
        let layoff = try #require(book.layoff(of: program, at: back))
        let push = try #require(program.current?.plan.days.first)
        let planned = push.prescriptions.map(\.sets)
        let easy = book.opening(push, in: program, backFrom: layoff)
        #expect(easy.isEasy)
        #expect(easy.day.prescriptions.map(\.sets) == planned.map { min($0, 2) })
        let whole = book.opening(push, in: program, backFrom: layoff, allSets: true)
        #expect(!whole.isEasy)
        #expect(whole.day.prescriptions.map(\.sets) == planned)
        let workout = WorkoutLog(context: container.mainContext).start(push, for: nil, at: back)
        let sets = workout.orderedExercises.map { entry in entry.sets.count { $0.type.isWork } }
        #expect(sets == planned.map { min($0, 2) })
        #expect(program.calendar?.week(of: back) == 3)
    }

    @Test("two weeks after the last workout there is a day to come back to")
    func layoffComeback() throws {
        let program = try trained(on: ["2026-10-07", "2026-10-14"])
        let athlete = Profile(context: container.mainContext).create(
            name: "Sam", account: .init(email: nil, appleUserID: "apple"), goal: .strength, experience: .intermediate)
        let comeback = try #require(book.comeback(for: athlete))
        #expect(comeback.from == Calendar.current.startOfDay(for: try day("2026-10-28")))
        #expect(comeback.days.map(\.name) == program.current?.plan.days.map(\.name))
    }

    @Test("a program with every week done isn't waiting for anyone")
    func layoffAfterTheEnd() throws {
        let program = try trained(on: ["2026-11-25"])
        let later = try day("2026-12-20")
        #expect(book.layoff(of: program, at: later) == nil)
    }
}
