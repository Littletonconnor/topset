import Contracts
import Foundation
import Store
import Testing

@testable import Programs

@MainActor
@Suite("Program card")
struct ProgramCardTests {
    let calendar = Calendar.current

    func day(_ month: Int, _ day: Int, hour: Int = 9) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour)))
    }

    var plan: ProgramSpec {
        let press = Prescription(
            slotKey: "push.1", exerciseID: "barbell-bench-press", sets: 3, reps: WireRange(min: 6, max: 8), target: .rpe
        )
        return ProgramSpec(
            name: "Test", goal: "muscle", weeks: 8, deload: nil,
            days: [
                ProgramDay(dayKey: "push", name: "Push", weekday: .mon, prescriptions: [press]),
                ProgramDay(dayKey: "pull", name: "Pull", weekday: .sat, prescriptions: [press]),
            ])
    }

    @Test("before the start the eyebrow counts down, then counts weeks")
    func eyebrow() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 8))
        #expect(ProgramCard.eyebrow(program, now: try day(12, 12)) == "Starts Monday · in 2 days")
        #expect(ProgramCard.eyebrow(program, now: try day(12, 13)) == "Starts Monday · tomorrow")
        #expect(ProgramCard.eyebrow(program, now: try day(12, 30)) == "Week 3 of 8")
    }

    @Test("with several phases the card says which one is on, then its week")
    func phaseDetail() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 4))
        let phase = ProgramPhase(seriesID: "prg", number: 1, of: 3, name: "More Reps")
        #expect(
            ProgramCard.phaseDetail(phase, calendar: program, now: try day(12, 12))
                == "3 phases · Starts Monday · in 2 days")
        #expect(
            ProgramCard.phaseDetail(phase, calendar: program, now: try day(12, 30)) == "Phase 1 of 3 · week 3 of 4")
        #expect(ProgramCard.phaseDetail(nil, calendar: program, now: try day(12, 30)) == nil)
    }

    @Test("before the start next names the first day, never today")
    func firstDay() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 8))
        let next = ProgramCard.next(
            plan, calendar: program, log: ProgramLog(programID: "prg", logged: []), at: .init(now: try day(12, 12)))
        #expect(next?.label == "Push · first day")
    }

    @Test("Start is blue on the day it is due, says now ahead of it, and goes when the week leaves nothing to lift")
    func start() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 8))
        let log = ProgramLog(programID: "prg", logged: [])
        let before = try #require(ProgramCard.next(plan, calendar: program, log: log, at: .init(now: try day(12, 12))))
        #expect(before.start?.title == "Start Push now")
        #expect(before.start?.isDue == false)
        let friday = try #require(ProgramCard.next(plan, calendar: program, log: log, at: .init(now: try day(12, 18))))
        #expect(friday.start?.title == "Start Pull now")
        let saturday = try #require(
            ProgramCard.next(plan, calendar: program, log: log, at: .init(now: try day(12, 19))))
        #expect(saturday.start?.title == "Start Pull")
        #expect(saturday.start?.isDue == true)
        #expect(saturday.planned == plan.days[1])
        let rest = ProgramCard.Next(
            day: ProgramDay(dayKey: "pull", name: "Pull", weekday: .sat, prescriptions: []), planned: plan.days[1],
            date: saturday.date, label: saturday.label, isDue: true)
        #expect(rest.start == nil)
    }

    @Test("once running, a done day hands over to the next one")
    func running() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 8))
        let saturday = try day(12, 19)
        #expect(
            ProgramCard.next(
                plan, calendar: program, log: ProgramLog(programID: "prg", logged: []), at: .init(now: saturday))?
                .label
                == "Pull · today")
        let pull = LoggedDay(date: saturday, programID: "prg", dayKey: "pull", name: "Pull")
        let after = ProgramCard.next(
            plan, calendar: program, log: ProgramLog(programID: "prg", logged: [pull]), at: .init(now: saturday))
        #expect(after?.label == "Push · Monday")
        let friday = try day(12, 18)
        #expect(
            ProgramCard.next(
                plan, calendar: program, log: ProgramLog(programID: "prg", logged: []), at: .init(now: friday))?.label
                == "Pull · tomorrow")
    }

    @Test("a rest day hands over to the next day, and a moved one is due on its new date")
    func changedWeek() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 8))
        let log = ProgramLog(programID: "prg", logged: [])
        func change(_ kind: DatedChange.Kind) -> DatedChange {
            DatedChange(week: 1, dayKey: "pull", name: "Pull", plannedOn: nil, kind: kind, summary: "")
        }
        let rest = ProgramCard.next(
            plan, calendar: program, log: log, at: .init(now: try day(12, 19), changes: [change(.rest)]))
        #expect(rest?.label == "Push · Monday")
        #expect(rest?.isDue == false)
        let moved = change(.moved(calendar.startOfDay(for: try day(12, 17))))
        let due = ProgramCard.next(plan, calendar: program, log: log, at: .init(now: try day(12, 17), changes: [moved]))
        #expect(due?.label == "Pull · today")
        #expect(due?.isDue == true)
    }

    @Test("a program that starts mid-week begins with its first day on or after the start")
    func midWeek() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-16", weeks: 8))
        let next = ProgramCard.next(
            plan, calendar: program, log: ProgramLog(programID: "prg", logged: []), at: .init(now: try day(12, 15)))
        #expect(next?.label == "Pull · first day")
    }

    @Test("a day done early in its week is not shown again on its own day")
    func doneEarly() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 8))
        let pull = LoggedDay(date: try day(12, 17), programID: "prg", dayKey: "pull", name: "Pull")
        let next = ProgramCard.next(
            plan, calendar: program, log: ProgramLog(programID: "prg", logged: [pull]), at: .init(now: try day(12, 19)))
        #expect(next?.label == "Push · Monday")
    }

    @Test("working out the next day from two weeks of workouts fits a frame")
    func nextIsFast() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 8))
        let start = try day(12, 14)
        let logged = (0..<28).map { index in
            LoggedDay(
                date: start.addingTimeInterval(Double(index) * 12 * 3_600), programID: "prg",
                dayKey: index.isMultiple(of: 2) ? "push" : "pull", name: "Push")
        }
        let log = ProgramLog(programID: "prg", logged: logged)
        let now = try day(12, 26)
        let clock = ContinuousClock()
        let times = (0..<20).map { _ in
            clock.measure { _ = ProgramCard.next(plan, calendar: program, log: log, at: .init(now: now)) }
        }
        // The tab works it out when its workouts change; a frame's main-thread budget is 8 ms. The fastest run:
        // the shared runner pausing the test or running other tests beside it only adds to a run.
        #expect(try #require(times.min()) < .milliseconds(8))
    }
}
