import Foundation
import Store
import Testing

@testable import History

@MainActor
@Suite("History counts")
struct HistoryCountsTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles") ?? .gmt
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 9)) ?? .distantPast
    }

    @Test("the week counts days trained from Monday, two workouts on one day once")
    func counts() {
        let starts = [
            date(2026, 12, 12), date(2026, 12, 12), date(2026, 12, 7),  // this week, Monday Dec 7 on
            date(2026, 12, 4), date(2025, 12, 31),  // before it
        ]
        #expect(HistoryCounts.week(starts, now: date(2026, 12, 12), calendar: calendar) == 2)
    }

    @Test("a week that starts in the old year is still one week")
    func newYear() {
        let starts = [date(2026, 12, 28), date(2027, 1, 1)]
        #expect(HistoryCounts.week(starts, now: date(2027, 1, 1), calendar: calendar) == 2)
    }

    @Test("while a program runs, the week is the program's: a Sunday start counts Sunday")
    func programWeek() throws {
        let starts = [13, 14, 15, 18, 20, 21, 23, 24, 25].map { date(2026, 12, $0) }
        let friday = date(2026, 12, 25)
        let program = try #require(ProgramCalendar(startedOn: "2026-12-13", weeks: 8, calendar: calendar))
        #expect(HistoryCounts.week(starts, now: friday, program: program, calendar: calendar) == 5)
        #expect(HistoryCounts.week(starts, now: friday, calendar: calendar) == 4)
    }

    @Test("a program that hasn't started or is over leaves the week Monday to Sunday")
    func outsideProgram() throws {
        let starts = [20, 21, 23, 24, 25].map { date(2026, 12, $0) }
        let friday = date(2026, 12, 25)
        for startedOn in ["2026-12-27", "2026-10-04"] {
            let program = try #require(ProgramCalendar(startedOn: startedOn, weeks: 8, calendar: calendar))
            #expect(HistoryCounts.week(starts, now: friday, program: program, calendar: calendar) == 4)
        }
    }

    @Test("the workouts read reach the start of a program week that began on any weekday")
    func reach() throws {
        let friday = date(2026, 12, 25)
        let reach = HistoryCounts.reach(now: friday, calendar: calendar)
        for day in 13...19 {
            let program = try #require(ProgramCalendar(startedOn: "2026-12-\(day)", weeks: 8, calendar: calendar))
            let week = try #require(program.weekInterval(containing: friday))
            #expect(reach.start <= week.start && week.end <= reach.end)
        }
    }
}
