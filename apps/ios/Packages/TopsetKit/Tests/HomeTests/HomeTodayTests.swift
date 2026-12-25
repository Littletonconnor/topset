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

    /// A workout of this program's day, by name, logged on a December date.
    private func logged(_ name: String, on day: Int) -> LoggedDay {
        LoggedDay(date: date(day), programID: "prg", dayKey: nil, name: name)
    }

    @Test("no program asks for one")
    func noProgram() {
        #expect(
            HomeToday.resolve(program: nil, calendar: nil, log: ProgramLog(programID: "prg", logged: []), now: date(16))
                == .noProgram)
    }

    @Test("no program, with workouts behind the lifter, offers one again")
    func again() {
        let next = NextAgain(workoutID: "ses_1", day: HomeFixtures.day("Lower", nil, sets: [3]), last: date(12))
        let today = HomeToday.resolve(
            program: nil, calendar: nil, log: ProgramLog(programID: "", logged: []),
            at: HomeToday.Moment(now: date(16), again: next))
        #expect(today == .again(next))
        #expect(today.lineupDay?.name == "Lower")
    }

    @Test("back from a break, the program goes on today with the next day of its week", arguments: [(30, 1), (31, 2)])
    func layoff(on december: Int, day: Int) {
        let layoff = Layoff(week: 1, of: 8)
        let today = HomeToday.resolve(
            program: plan, calendar: calendar, log: ProgramLog(programID: "prg", logged: []),
            at: HomeToday.Moment(now: date(december), layoff: layoff))
        #expect(today == .back(layoff, day: plan.days[day]))
        #expect(today.lineupDay == plan.days[day])
    }

    @Test("before the start date it previews the first day")
    func startsLater() {
        let today = HomeToday.resolve(
            program: plan, calendar: calendar, log: ProgramLog(programID: "prg", logged: []), now: date(11))
        guard case .startsLater(let day, _) = today else {
            Issue.record("got \(today)")
            return
        }
        #expect(day.name == "Squat")
    }

    @Test("a training day shows that day and the week")
    func trainingDay() {
        let today = HomeToday.resolve(
            program: plan, calendar: calendar, log: ProgramLog(programID: "prg", logged: []), now: date(16))
        guard case .today(let day, let week) = today else {
            Issue.record("got \(today)")
            return
        }
        #expect(day.name == "Deadlift")
        #expect(week == 1)
    }

    @Test("once today's workout is logged it points at the next session")
    func done() {
        let today = HomeToday.resolve(
            program: plan, calendar: calendar, log: ProgramLog(programID: "prg", logged: [logged("Deadlift", on: 16)]),
            now: date(16))
        guard case .done(let name, _, let next) = today else {
            Issue.record("got \(today)")
            return
        }
        #expect(name == "Deadlift")
        #expect(next?.day.name == "Upper")
    }

    @Test("another workout logged today leaves the planned day to start")
    func otherWorkout() {
        let today = HomeToday.resolve(
            program: plan, calendar: calendar, log: ProgramLog(programID: "prg", logged: [logged("Workout", on: 16)]),
            now: date(16))
        guard case .today(let day, _) = today else {
            Issue.record("got \(today)")
            return
        }
        #expect(day.name == "Deadlift")
    }

    @Test("after the last week the program is finished, not missing")
    func ended() {
        let finished = ProgramCalendar(startedOn: "2026-11-02", weeks: 2)
        let today = HomeToday.resolve(
            program: plan, calendar: finished, log: ProgramLog(programID: "prg", logged: []), now: date(16))
        #expect(today == .ended(name: "Starter"))
    }

    @Test("a day off is a rest day with the next session")
    func rest() {
        let today = HomeToday.resolve(
            program: plan, calendar: calendar, log: ProgramLog(programID: "prg", logged: []), now: date(17))
        guard case .rest(let next) = today else {
            Issue.record("got \(today)")
            return
        }
        #expect(next?.day.name == "Upper")
    }
}

extension HomeTodayTests {
    @Test("a day done earlier in its week shows as done on its own day")
    func doneEarly() {
        let early = LoggedDay(date: date(15), programID: "prg", dayKey: "deadlift", name: "Deadlift")
        let today = HomeToday.resolve(
            program: plan, calendar: calendar, log: ProgramLog(programID: "prg", logged: [early]), now: date(16))
        guard case .done(let name, let on, let next) = today else {
            Issue.record("got \(today)")
            return
        }
        #expect(name == "Deadlift")
        #expect(Calendar.current.isDate(on, inSameDayAs: date(15)))
        #expect(next?.day.name == "Upper")
    }

    @Test("a rest day on which a later day was done shows it done, and the next skips it")
    func doneOnARestDay() {
        let early = LoggedDay(date: date(17), programID: "prg", dayKey: "upper", name: "Upper")
        let today = HomeToday.resolve(
            program: plan, calendar: calendar, log: ProgramLog(programID: "prg", logged: [early]), now: date(17))
        guard case .done(let name, _, let next) = today else {
            Issue.record("got \(today)")
            return
        }
        #expect(name == "Upper")
        #expect(next?.day.name == "Squat")
    }

    @Test("another program's workout never counts")
    func otherProgram() {
        let other = LoggedDay(date: date(16), programID: "old", dayKey: "deadlift", name: "Deadlift")
        let today = HomeToday.resolve(
            program: plan, calendar: calendar, log: ProgramLog(programID: "prg", logged: [other]), now: date(16))
        guard case .today(let day, _) = today else {
            Issue.record("got \(today)")
            return
        }
        #expect(day.name == "Deadlift")
    }
}

/// Small plans for Home's tests.
enum HomeFixtures {
    static func day(_ name: String, _ weekday: Weekday?, sets: [Int]) -> ProgramDay {
        ProgramDay(
            dayKey: name.lowercased(), name: name, weekday: weekday,
            prescriptions: sets.enumerated().map { index, count in
                Prescription(
                    slotKey: "\(name.lowercased()).\(index + 1)", exerciseID: "back-squat", sets: count,
                    reps: WireRange(min: 4, max: 6), target: .rpe)
            })
    }
}

@Suite("Home today, any days")
struct HomeTodayAnyDaysTests {
    private let plan = ProgramSpec(
        name: "Flexible", goal: "strength", weeks: 8, schedule: .anyDays,
        days: [
            HomeFixtures.day("Squat", nil, sets: [4]),
            HomeFixtures.day("Deadlift", nil, sets: [4]),
            HomeFixtures.day("Upper", nil, sets: [3]),
        ])
    /// Week 1 starts Monday 14 December 2026.
    private let calendar = ProgramCalendar(startedOn: "2026-12-14", weeks: 8)

    private func date(_ day: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 9)) ?? .now
    }

    private func log(_ names: [(String, Int)]) -> ProgramLog {
        ProgramLog(
            programID: "prg",
            logged: names.map { LoggedDay(date: date($0.1), programID: "prg", dayKey: nil, name: $0.0) })
    }

    @Test("every day offers the first day not done, in order")
    func upNext() {
        let today = HomeToday.resolve(program: plan, calendar: calendar, log: log([("Squat", 14)]), now: date(17))
        #expect(today == .upNext(day: plan.days[1], place: 2, of: 3))
    }

    @Test("once every day of the week is in, the week is done until the next starts")
    func weekDone() {
        let all = log([("Squat", 14), ("Deadlift", 15), ("Upper", 16)])
        let today = HomeToday.resolve(program: plan, calendar: calendar, log: all, now: date(18))
        guard case .weekDone(3, let next) = today else {
            Issue.record("got \(today)")
            return
        }
        #expect(next?.day.name == "Squat")
        #expect(next.map { Calendar.current.isDate($0.date, inSameDayAs: date(21)) } == true)
    }

    @Test("a day trained today shows as done today")
    func doneToday() {
        let today = HomeToday.resolve(program: plan, calendar: calendar, log: log([("Squat", 16)]), now: date(16))
        guard case .done("Squat", _, let next) = today else {
            Issue.record("got \(today)")
            return
        }
        #expect(next?.day.name == "Deadlift")
    }
}
