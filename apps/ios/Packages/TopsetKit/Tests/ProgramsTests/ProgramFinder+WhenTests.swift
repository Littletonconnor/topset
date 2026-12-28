import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@testable import Programs

@MainActor
@Suite("When a ready-made program runs")
struct ProgramFinderWhenTests {
    private func athlete(_ experience: Experience, days: [Weekday]) -> Athlete {
        let athlete = Athlete(id: "ath_01JBX0A7Q4M2W7D1B5R6K3N0PZ")
        athlete.experience = experience
        athlete.trainingDays = days
        return athlete
    }

    /// Muscle All Over for a lifter who trains Monday, Tuesday, Thursday and Friday, as the page first shows it.
    private func muscle(_ finder: ProgramFinder) async throws -> ProgramSpec {
        #expect(await finder.find(.muscle, athlete: athlete(.intermediate, days: [.mon, .tue, .thu, .fri])))
        return try #require(finder.ready?.plan)
    }

    @Test("a Wednesday start on any days keeps the days in order with no weekdays, and set days bring them back")
    func wednesdayOnAnyDays() async throws {
        let finder = ProgramFinder()
        let plan = try await muscle(finder)
        let monday = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 28)))
        let wednesday = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 30)))
        finder.picked = wednesday
        let any = finder.laidOut(plan, .anyDays, now: monday)
        #expect(any.schedule == .anyDays)
        #expect(any.days.allSatisfy { $0.weekday == nil })
        #expect(any.days.map(\.name) == plan.days.map(\.name))
        #expect(finder.startOn(any.days, now: monday) == wednesday)
        let set = finder.laidOut(any, .setDays, now: monday)
        #expect(set.days.map(\.weekday) == [.thu, .fri, .mon, .tue])
        #expect(set.days.map(\.name) == plan.days.map(\.name))
        finder.picked = nil
        #expect(finder.startOn(any.days, now: monday) == monday)
    }

    @Test("a day moves in two taps: the plan waits for the second, and a swap on it stays")
    func moveADay() async throws {
        let finder = ProgramFinder()
        var plan = try await muscle(finder)
        plan.days[0].prescriptions[0].exerciseID = "pec-deck"
        let counts = finder.dayCounts(with: plan)
        let fewer = await finder.train(on: [.tue, .thu, .fri], from: plan)
        if let fewer {
            #expect(fewer.days.count == 3)
            #expect(finder.pending == nil)
        } else {
            #expect(!counts.contains(3))
            #expect(finder.daysNeeded(for: plan) != nil)
        }
        let moved = try #require(await finder.train(on: [.tue, .wed, .thu, .fri], from: fewer ?? plan))
        #expect(Set(moved.days.compactMap(\.weekday)) == [.tue, .wed, .thu, .fri])
        #expect(moved.days[0].prescriptions[0].exerciseID == "pec-deck")
        #expect(finder.pending == nil)
    }

    @Test("a program that runs one length says so until the days match")
    func oneLength() async throws {
        let finder = ProgramFinder()
        let program = try #require(ReadyProgram.all.first { $0.versions.map(\.days.count) == [4] })
        let lifter = athlete(.intermediate, days: [.mon, .tue, .thu, .fri])
        #expect(await finder.change(to: program, athlete: lifter))
        let plan = try #require(finder.ready?.plan)
        #expect(await finder.train(on: [.mon, .tue, .thu], from: plan) == nil)
        #expect(finder.pending == [.mon, .tue, .thu])
        #expect(finder.daysNeeded(for: plan) == "This program runs 4 days a week.")
        finder.dropPending()
        #expect(finder.daysNeeded(for: plan) == nil)
    }

    @Test("a program built for the weekend stays on it, and asks only when it starts")
    func weekend() async throws {
        let finder = ProgramFinder()
        let program = try #require(ReadyProgram.all.first { $0.weekdays != nil })
        #expect(await finder.change(to: program, athlete: nil))
        #expect(!finder.picksDays)
        let plan = try #require(finder.ready?.plan)
        #expect(Set(finder.laidOut(plan, .anyDays).days.compactMap(\.weekday)) == [.sat, .sun])
    }

    @Test("started on a Wednesday on any days, its first day is due that Wednesday")
    func startsOnWednesday() async throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let finder = ProgramFinder()
        let plan = try await muscle(finder)
        let monday = ProgramCalendar.nextMonday(after: .now.addingTimeInterval(86_400))
        let wednesday = try #require(Calendar.current.date(byAdding: .day, value: 2, to: monday))
        finder.picked = wednesday
        let laid = finder.laidOut(plan, .anyDays)
        let program = ProgramBook(context: container.mainContext).start(laid, startOn: finder.startOn(laid.days))
        #expect(program.startedOn == LocalDate.string(for: wednesday))
        #expect(program.current?.plan.schedule == .anyDays)
        let first = try #require(program.calendar?.firstSession(in: laid.days))
        #expect(first.day.name == plan.days.first?.name)
        #expect(Calendar.current.isDate(first.date, inSameDayAs: wednesday))
    }

    @Test("the button names the day: today, the weekday within a week, the date after that")
    func startTitle() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        func day(_ day: Int) throws -> Date {
            try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: day)))
        }
        let monday = try day(21)
        #expect(ReadyProgramScreen.startTitle(monday, now: monday, calendar: calendar) == "Start today")
        #expect(ReadyProgramScreen.startTitle(try day(23), now: monday, calendar: calendar) == "Start Wednesday")
        #expect(ReadyProgramScreen.startTitle(try day(28), now: monday, calendar: calendar) == "Start Mon, Dec 28")
    }
}
