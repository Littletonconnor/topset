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
}
