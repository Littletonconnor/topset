import Contracts
import Foundation
import Testing

@testable import Store

@Suite("Program calendar")
struct ProgramCalendarTests {
    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Chicago") ?? .gmt
        return calendar
    }

    func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 9)) ?? .distantPast
    }

    @Test("weeks count from the first Monday and stay inside the program")
    func weeks() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-11-16", weeks: 8, calendar: calendar))
        #expect(program.week(of: date(2026, 11, 16)) == 1)
        #expect(program.week(of: date(2026, 11, 22)) == 1)
        #expect(program.week(of: date(2026, 12, 2)) == 3)
        #expect(program.currentWeek(now: date(2026, 11, 1)) == 1)
        #expect(program.currentWeek(now: date(2027, 3, 1)) == 8)
        #expect(program.weekday(of: date(2026, 12, 2)) == .wed)
        #expect(calendar.isDate(program.date(week: 3, weekday: .wed), inSameDayAs: date(2026, 12, 2)))
    }

    @Test("the program's span runs from its first Monday through its last week")
    func interval() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-11-16", weeks: 2, calendar: calendar))
        #expect(program.interval.start == calendar.startOfDay(for: date(2026, 11, 16)))
        #expect(program.interval.end == calendar.startOfDay(for: date(2026, 11, 30)))
    }

    @Test("the next Monday is today on a Monday")
    func nextMonday() {
        let monday = ProgramCalendar.nextMonday(after: date(2026, 12, 7), calendar: calendar)
        #expect(calendar.isDate(monday, inSameDayAs: date(2026, 12, 7)))
        let fromTuesday = ProgramCalendar.nextMonday(after: date(2026, 12, 8), calendar: calendar)
        #expect(calendar.isDate(fromTuesday, inSameDayAs: date(2026, 12, 14)))
    }

    @Test("a mid-week start keeps calendar weeks from that Monday and starts on its day")
    func midWeekStart() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-16", weeks: 8, calendar: calendar))
        #expect(calendar.isDate(program.start, inSameDayAs: date(2026, 12, 14)))
        #expect(program.week(of: date(2026, 12, 20)) == 1)
        #expect(program.week(of: date(2026, 12, 21)) == 2)
        #expect(!program.hasStarted(now: date(2026, 12, 15)))
        #expect(program.hasStarted(now: date(2026, 12, 16)))
        #expect(!program.isInProgram(date(2026, 12, 14)))
        #expect(program.isInProgram(date(2026, 12, 17)))
        let first = try #require(program.firstSession(in: PlanFixtures.plan.days))
        #expect(first.day.name == "Push A")
        #expect(calendar.isDate(first.date, inSameDayAs: date(2026, 12, 16)))
        let fromThursday = try #require(ProgramCalendar(startedOn: "2026-12-17", weeks: 8, calendar: calendar))
        let next = try #require(fromThursday.firstSession(in: PlanFixtures.plan.days))
        #expect(next.day.name == "Legs A")
        #expect(calendar.isDate(next.date, inSameDayAs: date(2026, 12, 21)))
    }

    @Test("a new program starts today on a training day, else next Monday")
    func defaultStart() {
        let days = [ProgramDay(dayKey: "push", name: "Push", weekday: .wed, prescriptions: [])]
        let wednesday = ProgramCalendar.defaultStart(for: days, now: date(2026, 12, 16), calendar: calendar)
        #expect(calendar.isDate(wednesday, inSameDayAs: date(2026, 12, 16)))
        let thursday = ProgramCalendar.defaultStart(for: days, now: date(2026, 12, 17), calendar: calendar)
        #expect(calendar.isDate(thursday, inSameDayAs: date(2026, 12, 21)))
    }

    @Test("today's day, else the next one this week")
    func today() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-11-30", weeks: 8, calendar: calendar))
        let days = PlanFixtures.plan.days
        #expect(ProgramCalendar.day(for: date(2026, 12, 2), in: days, calendar: program)?.name == "Push A")
        #expect(ProgramCalendar.day(for: date(2026, 12, 1), in: days, calendar: program)?.name == "Push A")
    }
}
