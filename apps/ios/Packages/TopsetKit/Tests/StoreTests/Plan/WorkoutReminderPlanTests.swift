import Contracts
import Foundation
import Testing

@testable import Store

@Suite("Workout reminder plan")
struct WorkoutReminderPlanTests {
    var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Chicago") ?? .gmt
        return calendar
    }

    /// Monday 7 December 2026 is the program's first day.
    func at(_ day: Int, _ hour: Int = 18) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour)) ?? .distantPast
    }

    func plan(
        _ weekdays: [Weekday?], changes: [DatedChange] = [], done: [(key: String, day: Int)] = [],
        training: [Weekday] = []
    ) throws -> WorkoutReminderPlan {
        let days = zip(["a", "b"], weekdays).map { key, weekday in
            ProgramDay(dayKey: key, name: key == "a" ? "Push" : "Pull", weekday: weekday, prescriptions: [])
        }
        let schedule = try #require(ProgramCalendar(startedOn: "2026-12-07", weeks: 2, calendar: calendar))
        let log = ProgramLog(
            programID: "p",
            logged: done.map { LoggedDay(date: at($0.day, 9), programID: "p", dayKey: $0.key, name: "") })
        return WorkoutReminderPlan(
            program: .init(days: days, calendar: schedule, changes: changes, log: log), trainingDays: training,
            minutes: 18 * 60)
    }

    @Test("set days remind on their dates, by name, until the program ends")
    func setDays() throws {
        let found = try plan([.mon, .thu]).reminders(now: at(7, 9), trainedToday: false, calendar: calendar)
        #expect(
            found == [
                .init(at: at(7), day: "Push"), .init(at: at(10), day: "Pull"), .init(at: at(14), day: "Push"),
                .init(at: at(17), day: "Pull"),
            ])
    }

    @Test("a moved day reminds on its new date, a rest day doesn't, and a day done early isn't asked for again")
    func changedWeek() throws {
        let changes = [
            DatedChange(week: 1, dayKey: "a", name: "Push", plannedOn: at(7), kind: .moved(at(8, 0)), summary: ""),
            DatedChange(week: 2, dayKey: "a", name: "Push", plannedOn: at(14), kind: .rest, summary: ""),
        ]
        let found = try plan([.mon, .thu], changes: changes, done: [("b", 7)])
            .reminders(now: at(7, 9), trainedToday: true, calendar: calendar)
        #expect(found == [.init(at: at(8), day: "Push"), .init(at: at(17), day: "Pull")])
    }

    @Test("a program that starts later takes over the reminders from its first day")
    func waiting() throws {
        var plan = try plan([.mon, .thu])
        let schedule = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 1, calendar: calendar))
        plan.waiting = .init(
            days: [ProgramDay(dayKey: "x", name: "Legs", weekday: .tue, prescriptions: [])], calendar: schedule,
            changes: [], log: ProgramLog(programID: "q", logged: []))
        let found = plan.reminders(now: at(7, 9), trainedToday: false, calendar: calendar)
        #expect(
            found == [.init(at: at(7), day: "Push"), .init(at: at(10), day: "Pull"), .init(at: at(15), day: "Legs")])
    }

    @Test("on any days the training days name each week's days in order, and stop once they are done")
    func anyDays() throws {
        let found = try plan([nil, nil], done: [("a", 7)], training: [.tue, .wed])
            .reminders(now: at(8, 9), trainedToday: false, calendar: calendar)
        #expect(
            found.prefix(3) == [
                .init(at: at(8), day: "Pull"), .init(at: at(15), day: "Push"), .init(at: at(16), day: "Pull"),
            ])
    }

    @Test("with no program the training days remind, never on a day already trained or a time gone by")
    func noProgram() {
        let plan = WorkoutReminderPlan(program: nil, trainingDays: [.mon, .thu], minutes: 18 * 60)
        #expect(plan.reminders(now: at(7, 9), trainedToday: false, calendar: calendar).first?.at == at(7))
        #expect(plan.reminders(now: at(7, 9), trainedToday: true, calendar: calendar).first?.at == at(10))
        #expect(plan.reminders(now: at(7, 19), trainedToday: false, calendar: calendar).first?.at == at(10))
        #expect(plan.reminders(now: at(7, 9), trainedToday: false, calendar: calendar).count == 8)
    }
}
