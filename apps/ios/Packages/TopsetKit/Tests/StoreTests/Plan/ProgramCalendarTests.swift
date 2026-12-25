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

    @Test("weeks count from the first day and stay inside the program")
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

    @Test("the program's span runs from its first day through its last week")
    func interval() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-11-16", weeks: 2, calendar: calendar))
        #expect(program.interval.start == calendar.startOfDay(for: date(2026, 11, 16)))
        #expect(program.interval.end == calendar.startOfDay(for: date(2026, 11, 30)))
    }

    @Test("the week around a date runs seven days from the program's weekday, and none outside it")
    func weekInterval() throws {
        let resume = ProgramResume(stoppedOn: "2026-12-16", resumedOn: "2026-12-24", week: 1)
        let program = try #require(
            ProgramCalendar(startedOn: "2026-12-13", weeks: 2, resumes: [resume], calendar: calendar))
        let week = try #require(program.weekInterval(containing: date(2026, 12, 25)))
        #expect(week.start == calendar.startOfDay(for: date(2026, 12, 24)))
        #expect(week.end == calendar.startOfDay(for: date(2026, 12, 31)))
        #expect(program.weekInterval(containing: date(2026, 12, 12)) == nil)
        #expect(program.weekInterval(containing: date(2026, 12, 20)) == nil)
        #expect(program.weekInterval(containing: date(2027, 1, 7)) == nil)
    }

    @Test("the next Monday is today on a Monday")
    func nextMonday() {
        let monday = ProgramCalendar.nextMonday(after: date(2026, 12, 7), calendar: calendar)
        #expect(calendar.isDate(monday, inSameDayAs: date(2026, 12, 7)))
        let fromTuesday = ProgramCalendar.nextMonday(after: date(2026, 12, 8), calendar: calendar)
        #expect(calendar.isDate(fromTuesday, inSameDayAs: date(2026, 12, 14)))
    }

    @Test("a mid-week start runs its weeks from that day")
    func midWeekStart() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-16", weeks: 8, calendar: calendar))
        #expect(calendar.isDate(program.start, inSameDayAs: date(2026, 12, 16)))
        #expect(program.week(of: date(2026, 12, 22)) == 1)
        #expect(program.week(of: date(2026, 12, 23)) == 2)
        #expect(calendar.isDate(program.date(week: 1, weekday: .mon), inSameDayAs: date(2026, 12, 21)))
        #expect(calendar.isDate(program.lastDate(week: 1), inSameDayAs: date(2026, 12, 22)))
        #expect(program.inWeekOrder(PlanFixtures.plan.days).map(\.name) == ["Push A", "Legs A"])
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

    @Test("a Sunday start runs Sunday to Saturday, with its first day first")
    func sundayStart() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-13", weeks: 2, calendar: calendar))
        #expect(program.week(of: date(2026, 12, 19)) == 1)
        #expect(program.week(of: date(2026, 12, 20)) == 2)
        #expect(program.offset(of: .sun) == 0)
        #expect(calendar.isDate(program.date(week: 2, weekday: .mon), inSameDayAs: date(2026, 12, 21)))
        #expect(program.interval.end == calendar.startOfDay(for: date(2026, 12, 27)))
        let days = PlanFixtures.plan.days
        #expect(ProgramCalendar.day(for: date(2026, 12, 13), in: days, calendar: program)?.name == "Legs A")
        #expect(ProgramCalendar.day(for: date(2026, 12, 15), in: days, calendar: program)?.name == "Push A")
        #expect(program.inWeekOrder(days).map(\.name) == ["Legs A", "Push A"])
    }

    @Test("today's day, else the next one this week")
    func today() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-11-30", weeks: 8, calendar: calendar))
        let days = PlanFixtures.plan.days
        #expect(ProgramCalendar.day(for: date(2026, 12, 2), in: days, calendar: program)?.name == "Push A")
        #expect(ProgramCalendar.day(for: date(2026, 12, 1), in: days, calendar: program)?.name == "Push A")
    }

    @Test("a resumed program runs week 3 again from the day it picked up, and no week while stopped")
    func resumed() throws {
        // Started Monday 2 November, stopped Wednesday 18 November in week 3, picked up Thursday 10 December.
        let resume = ProgramResume(stoppedOn: "2026-11-18", resumedOn: "2026-12-10", week: 3)
        let program = try #require(
            ProgramCalendar(startedOn: "2026-11-02", weeks: 8, resumes: [resume], calendar: calendar))
        #expect(program.week(of: date(2026, 11, 10)) == 2)
        #expect(program.week(of: date(2026, 11, 18)) == 3)
        #expect(program.week(of: date(2026, 12, 10)) == 3)
        #expect(program.week(of: date(2026, 12, 17)) == 4)
        #expect(program.isStopped(on: date(2026, 11, 25)))
        #expect(!program.isInProgram(date(2026, 11, 25)))
        #expect(program.isInProgram(date(2026, 12, 16)))
        #expect(program.firstDay == calendar.startOfDay(for: date(2026, 11, 2)))
        #expect(program.firstDate(week: 2) == calendar.startOfDay(for: date(2026, 11, 9)))
        #expect(program.firstDate(week: 3) == calendar.startOfDay(for: date(2026, 12, 10)))
        #expect(calendar.isDate(program.date(week: 3, weekday: .mon), inSameDayAs: date(2026, 12, 14)))
        #expect(calendar.isDate(program.date(week: 2, weekday: .wed), inSameDayAs: date(2026, 11, 11)))
        #expect(program.offset(of: .thu) == 0)
        #expect(program.interval.end == calendar.startOfDay(for: date(2027, 1, 21)))
    }
}
