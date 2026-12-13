import Contracts
import Foundation
import Store
import Testing

@testable import Programs

@MainActor
@Suite("Current program row")
struct CurrentProgramRowTests {
    @Test("a program that hasn't begun says when it starts, then counts weeks")
    func position() throws {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = try #require(TimeZone(identifier: "America/Los_Angeles"))
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 8, calendar: calendar))
        let friday = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: 20)))
        let later = try #require(calendar.date(from: DateComponents(year: 2027, month: 1, day: 6, hour: 9)))
        #expect(CurrentProgramRow.position(program, now: friday).hasPrefix("Starts "))
        #expect(CurrentProgramRow.position(program, now: later) == "Current · week 4 of 8")
    }

    @Test("before the start the next line names the first day, never today")
    func firstDay() throws {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = try #require(TimeZone(identifier: "America/Los_Angeles"))
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 8, calendar: calendar))
        let press = Prescription(
            slotKey: "push.1", exerciseID: "barbell-bench-press", sets: 3, reps: WireRange(min: 6, max: 8), target: .rpe
        )
        let plan = ProgramSpec(
            name: "Test", goal: "muscle", weeks: 8, deload: nil,
            days: [
                ProgramDay(dayKey: "push", name: "Push", weekday: .mon, prescriptions: [press]),
                ProgramDay(dayKey: "pull", name: "Pull", weekday: .sat, prescriptions: [press]),
            ])
        let saturday = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 15)))
        let tuesday = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 9)))
        #expect(
            CurrentProgramRow.nextText(plan, calendar: program, now: saturday)
                == "2 days a week · first: Push on Monday")
        #expect(
            CurrentProgramRow.nextText(plan, calendar: program, now: tuesday) == "2 days a week · next: Pull Saturday")
    }
}
