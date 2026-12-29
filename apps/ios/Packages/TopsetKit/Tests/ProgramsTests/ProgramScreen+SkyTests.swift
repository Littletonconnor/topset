import Contracts
import Foundation
import Testing

@testable import Programs

@MainActor
@Suite("The top of a program's page")
struct ProgramScreenSkyTests {
    @Test("a program ahead says when it starts, by weekday inside a week")
    func starts() throws {
        let calendar = Calendar.current
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 28, hour: 9)))
        let starts = { (days: Int) in
            ProgramScreen.starts(
                calendar.date(byAdding: .day, value: days, to: now) ?? now, now: now, calendar: calendar)
        }
        #expect(starts(1) == "Starts tomorrow")
        #expect(starts(3) == "Starts Thursday")
        #expect(starts(14) == "Starts Jan 11")
    }

    @Test("a plate's note names gold only once there is some")
    func note() {
        #expect(!ProgramScreen.plateNote(isAhead: false, hasBest: false).contains("Gold"))
        #expect(ProgramScreen.plateNote(isAhead: false, hasBest: true).contains("Gold"))
    }

    @Test("the weeks ahead read right for one of each")
    func weeks() {
        let plan = { (weeks: Int) in
            ProgramSpec(
                name: "Block", goal: "muscle", weeks: weeks,
                days: [ProgramDay(dayKey: "a", name: "A", weekday: .mon, prescriptions: [])])
        }
        #expect(ProgramScreen.weeksAhead(plan(1), phases: nil) == "1 workout in 1 week")
        #expect(ProgramScreen.weeksAhead(plan(6), phases: nil) == "1 workout a week for 6 weeks")
    }
}
