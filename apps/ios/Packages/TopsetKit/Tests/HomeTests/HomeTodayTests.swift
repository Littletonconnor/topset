import Contracts
import Foundation
import Store
import Testing

@testable import Home

@Suite("Home today")
struct HomeTodayTests {
    private let plan = ProgramSpec(
        name: "Starter", goal: "strength", weeks: 8,
        days: [
            HomeFixtures.day("Squat", .mon, sets: [4]),
            HomeFixtures.day("Deadlift", .wed, sets: [4]),
            HomeFixtures.day("Upper", .fri, sets: [3]),
        ])
    /// Week 1 starts Monday 14 December 2026.
    private let calendar = ProgramCalendar(startedOn: "2026-12-14", weeks: 8)

    private func date(_ day: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 9)) ?? .now
    }

    @Test("no program asks for one")
    func noProgram() {
        #expect(HomeToday.resolve(program: nil, calendar: nil, doneToday: [], now: date(16)) == .noProgram)
    }

    @Test("before the start date it previews the first day")
    func startsLater() {
        let today = HomeToday.resolve(program: plan, calendar: calendar, doneToday: [], now: date(11))
        guard case .startsLater(let day, _) = today else {
            Issue.record("got \(today)")
            return
        }
        #expect(day.name == "Squat")
    }

    @Test("a training day shows that day and the week")
    func trainingDay() {
        let today = HomeToday.resolve(program: plan, calendar: calendar, doneToday: [], now: date(16))
        guard case .today(let day, let week) = today else {
            Issue.record("got \(today)")
            return
        }
        #expect(day.name == "Deadlift")
        #expect(week == 1)
    }

    @Test("once today's workout is logged it points at the next session")
    func done() {
        let today = HomeToday.resolve(program: plan, calendar: calendar, doneToday: ["Deadlift"], now: date(16))
        guard case .done(let name, let next) = today else {
            Issue.record("got \(today)")
            return
        }
        #expect(name == "Deadlift")
        #expect(next?.day.name == "Upper")
    }

    @Test("another workout logged today leaves the planned day to start")
    func otherWorkout() {
        let today = HomeToday.resolve(program: plan, calendar: calendar, doneToday: ["Workout"], now: date(16))
        guard case .today(let day, _) = today else {
            Issue.record("got \(today)")
            return
        }
        #expect(day.name == "Deadlift")
    }

    @Test("after the last week the program is finished, not missing")
    func ended() {
        let finished = ProgramCalendar(startedOn: "2026-11-02", weeks: 2)
        let today = HomeToday.resolve(program: plan, calendar: finished, doneToday: [], now: date(16))
        #expect(today == .ended(name: "Starter"))
    }

    @Test("a day off is a rest day with the next session")
    func rest() {
        let today = HomeToday.resolve(program: plan, calendar: calendar, doneToday: [], now: date(17))
        guard case .rest(let next) = today else {
            Issue.record("got \(today)")
            return
        }
        #expect(next?.day.name == "Upper")
    }
}

/// Small plans for Home's tests.
enum HomeFixtures {
    static func day(_ name: String, _ weekday: Weekday, sets: [Int]) -> ProgramDay {
        ProgramDay(
            dayKey: name.lowercased(), name: name, weekday: weekday,
            prescriptions: sets.enumerated().map { index, count in
                Prescription(
                    slotKey: "\(name.lowercased()).\(index + 1)", exerciseID: "back-squat", sets: count,
                    reps: WireRange(min: 4, max: 6), target: .rpe)
            })
    }
}
