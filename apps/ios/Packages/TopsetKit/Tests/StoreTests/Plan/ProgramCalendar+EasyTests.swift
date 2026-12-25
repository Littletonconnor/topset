import Contracts
import Foundation
import Testing

@testable import Store

/// An easy week after a long break: week 5 comes next, so it stands on week 4's place.
extension ProgramCalendarTests {
    private func backInDecember() throws -> ProgramCalendar {
        try #require(
            ProgramCalendar(
                startedOn: "2026-10-05", weeks: 8,
                resumes: [ProgramResume(stoppedOn: "2026-11-01", resumedOn: "2026-12-14", week: 4, easy: true)],
                calendar: calendar))
    }

    private var days: [ProgramDay] {
        [("a", Weekday.mon), ("b", .wed), ("c", .fri)].map {
            ProgramDay(dayKey: $0.0, name: $0.0, weekday: $0.1, prescriptions: [])
        }
    }

    @Test("only the first week back is easy, and the next is the one the program goes on with")
    func easyWeek() throws {
        let program = try backInDecember()
        #expect(program.weekText(program.week(of: date(2026, 12, 16))) == "Easy week")
        #expect(program.weekText(program.week(of: date(2026, 12, 21))) == "Week 5 of 8")
        #expect(program.easyStart(week: 4) == calendar.startOfDay(for: date(2026, 12, 14)))
        #expect(program.easyStart(week: 5) == nil)
        #expect(program.easyWeeks.count == 1)
    }

    @Test("the week it stands in for keeps its workouts")
    func keepsPlates() throws {
        let before = [26, 28, 30].map { day in
            LoggedDay(
                date: date(2026, 10, day), programID: "p", dayKey: ["a", "b", "c"][(day - 26) / 2], name: "")
        }
        let log = ProgramLog(programID: "p", logged: before)
        #expect(try backInDecember().mostDone(week: 4, days: days, log: log) == 3)
    }

    @Test("back on a rest day, today is the next day of the week; on any days, the first")
    func comeback() {
        #expect(ProgramCalendar.comeback(days, on: date(2026, 12, 15), calendar: calendar)?.dayKey == "b")
        #expect(ProgramCalendar.comeback(days, on: date(2026, 12, 19), calendar: calendar)?.dayKey == "a")
        let any = [ProgramDay(dayKey: "x", name: "x", weekday: nil, prescriptions: [])]
        #expect(ProgramCalendar.comeback(any, on: date(2026, 12, 19), calendar: calendar)?.dayKey == "x")
    }
}
