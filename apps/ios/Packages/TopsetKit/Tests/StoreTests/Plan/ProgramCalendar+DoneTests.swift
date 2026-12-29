import Contracts
import Foundation
import Testing

@testable import Store

@Suite("Program days done")
struct ProgramCalendarDoneTests {
    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Chicago") ?? .gmt
        return calendar
    }

    func date(_ day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 9)) ?? .distantPast
    }

    func day(_ key: String, _ weekday: Weekday) -> ProgramDay {
        ProgramDay(dayKey: key, name: key.capitalized, weekday: weekday, prescriptions: [])
    }

    var days: [ProgramDay] { [day("a", .mon), day("b", .wed), day("c", .fri)] }

    func logged(_ key: String?, name: String = "Workout", on day: Int, program: String? = "prg") -> LoggedDay {
        LoggedDay(date: date(day), programID: program, dayKey: key, name: name)
    }

    @Test("each week counts its workouts on a day with a new best, and no other program's")
    func bests() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 2, calendar: calendar))
        let log = ProgramLog(
            programID: "prg",
            logged: [logged("a", on: 14), logged("b", on: 16), logged("a", on: 21), logged("b", on: 23, program: "x")])
        #expect(
            program.bestByWeek(days: days, log: log, bests: ["2026-12-14", "2026-12-21", "2026-12-23"]) == [1, 1])
        #expect(program.bestByWeek(days: days, log: log, bests: []) == [0, 0])
    }

    @Test("a day counts done anywhere in its program week, early or late")
    func earlyOrLate() throws {
        // Weeks run Monday 14 to Sunday 20 December.
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 8, calendar: calendar))
        let done = program.done(
            week: 1, days: days, log: ProgramLog(programID: "prg", logged: [logged("c", on: 15), logged("a", on: 16)]))
        #expect(Set(done.keys) == ["a", "c"])
        #expect(done["c"] == calendar.startOfDay(for: date(15)))
        #expect(
            program.done(week: 2, days: days, log: ProgramLog(programID: "prg", logged: [logged("c", on: 15)])).isEmpty)
    }

    @Test("another program's workout never counts; a workout with no day matches by name")
    func matching() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 8, calendar: calendar))
        let other = logged("a", on: 14, program: "old")
        let named = logged(nil, name: "B", on: 16, program: nil)
        let done = program.done(week: 1, days: days, log: ProgramLog(programID: "prg", logged: [other, named]))
        #expect(Set(done.keys) == ["b"])
    }

    @Test("next skips days done this week and stays inside the program")
    func upNext() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 1, calendar: calendar))
        // Friday's C was done on Tuesday, so on Thursday nothing is left in the only week.
        let next = program.upNext(
            days, log: ProgramLog(programID: "prg", logged: [logged("c", on: 15)]), from: date(16))
        #expect(next?.day.dayKey == "b")
        #expect(
            program.upNext(days, log: ProgramLog(programID: "prg", logged: [logged("c", on: 15)]), from: date(17))
                == nil)
    }

    @Test("before the start, next is the first day")
    func beforeStart() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 8, calendar: calendar))
        let next = program.upNext(days, log: ProgramLog(programID: "prg", logged: []), from: date(12))
        #expect(next?.day.dayKey == "a")
        #expect(next?.date == calendar.startOfDay(for: date(14)))
    }

    @Test("a program day logged before the first day moves the start to that day")
    func earlyStart() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 8, calendar: calendar))
        #expect(
            program.earlyStart(log: ProgramLog(programID: "prg", logged: [logged("c", on: 13)]))
                == calendar.startOfDay(for: date(13)))
        #expect(
            program.earlyStart(log: ProgramLog(programID: "prg", logged: [logged("c", on: 13, program: "old")])) == nil)
        #expect(program.earlyStart(log: ProgramLog(programID: "prg", logged: [logged("c", on: 15)])) == nil)
    }

    @Test("on any days the next is the first day not done this week, then next week's first")
    func anyDaysInOrder() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 2, calendar: calendar))
        let loose = [
            ProgramDay(dayKey: "a", name: "A", weekday: nil, prescriptions: []),
            ProgramDay(dayKey: "b", name: "B", weekday: nil, prescriptions: []),
        ]
        #expect(ProgramCalendar.runsOnAnyDays(loose))
        let one = ProgramLog(programID: "prg", logged: [logged("a", on: 14)])
        let next = program.upNext(loose, log: one, from: date(17))
        #expect(next?.day.dayKey == "b")
        #expect(next.map { calendar.isDate($0.date, inSameDayAs: date(17)) } == true)
        let both = ProgramLog(programID: "prg", logged: [logged("a", on: 14), logged("b", on: 15)])
        let later = program.upNext(loose, log: both, from: date(17))
        #expect(later?.day.dayKey == "a")
        #expect(later.map { calendar.isDate($0.date, inSameDayAs: date(21)) } == true)
        #expect(ProgramCalendar.position(of: loose[1], in: loose) == 2)
    }

    @Test("each week counts its own days done, and weeks to come have none")
    func doneByWeek() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 3, calendar: calendar))
        let log = ProgramLog(
            programID: "prg", logged: [logged("a", on: 14), logged("c", on: 18), logged("a", on: 21)])
        #expect(program.doneByWeek(days: days, log: log) == [2, 1, 0])
    }

    @Test("a week picked up again after a stop starts over: days done before the stop don't count")
    func resumedWeekStartsOver() throws {
        // Weeks run from Monday 30 November; stopped Wednesday 2 December, picked week 1 up again Thursday 17.
        let resume = ProgramResume(stoppedOn: "2026-12-02", resumedOn: "2026-12-17", week: 1)
        let program = try #require(
            ProgramCalendar(startedOn: "2026-11-30", weeks: 8, resumes: [resume], calendar: calendar))
        let log = ProgramLog(programID: "prg", logged: [logged("a", on: 1), logged("c", on: 18)])
        #expect(Set(program.done(week: 1, days: days, log: log).keys) == ["c"])
    }
}
