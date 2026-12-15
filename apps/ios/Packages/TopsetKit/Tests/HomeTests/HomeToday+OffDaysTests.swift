import Contracts
import Foundation
import Store
import Testing

@testable import Home

/// Off days: a rest day, a moved day and a lighter day, as the lifter or
/// their AI changed this week.
@Suite("Home today, off days")
struct HomeTodayOffDaysTests {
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

    private func logged(_ name: String, on day: Int) -> LoggedDay {
        LoggedDay(date: date(day), programID: "prg", dayKey: nil, name: name)
    }

    private func change(_ dayKey: String, on day: Int, _ kind: DatedChange.Kind, reason: String? = nil) -> DatedChange {
        DatedChange(
            week: 1, dayKey: dayKey, name: dayKey.capitalized, plannedOn: Calendar.current.startOfDay(for: date(day)),
            kind: kind, summary: "Lighter day", reason: reason, author: reason == nil ? nil : "Claude")
    }

    private func midnight(_ day: Int) -> Date { Calendar.current.startOfDay(for: date(day)) }

    private func resolve(_ now: Int, _ changes: [DatedChange], logged: [LoggedDay] = []) -> HomeToday {
        HomeToday.resolve(
            program: plan, calendar: calendar, log: ProgramLog(programID: "prg", logged: logged),
            at: HomeToday.Moment(now: date(now), changes: changes))
    }

    @Test("a rest day today says so, with the reason, and points at the next session")
    func restDay() {
        let rest = change("deadlift", on: 16, .rest, reason: "Zero sleep")
        guard case .off(let day, let change, let next) = resolve(16, [rest]) else {
            Issue.record("got \(resolve(16, [rest]))")
            return
        }
        #expect(day.name == "Deadlift")
        #expect(change.reasonLine == "Claude: Zero sleep")
        #expect(next?.day.name == "Upper")
    }

    @Test("a moved day is off on its planned day and runs on its new date")
    func movedDay() {
        let moved = change("deadlift", on: 16, .moved(midnight(17)))
        guard case .off(_, let change, _) = resolve(16, [moved]), case .moved = change.kind else {
            Issue.record("got \(resolve(16, [moved]))")
            return
        }
        guard case .today(let day, _) = resolve(17, [moved]) else {
            Issue.record("got \(resolve(17, [moved]))")
            return
        }
        #expect(day.name == "Deadlift")
    }

    @Test("the next session passes over a rest day and finds a moved day on its new date")
    func nextSession() {
        let rest = change("upper", on: 18, .rest)
        guard case .done(_, _, let next) = resolve(16, [rest], logged: [logged("Deadlift", on: 16)]) else {
            Issue.record("expected done")
            return
        }
        #expect(next?.day.name == "Squat")
        let moved = change("deadlift", on: 16, .moved(midnight(17)))
        guard case .done(_, _, let after) = resolve(14, [moved], logged: [logged("Squat", on: 14)]) else {
            Issue.record("expected done")
            return
        }
        #expect(after?.day.name == "Deadlift")
        #expect(after.map { Calendar.current.isDate($0.date, inSameDayAs: date(17)) } == true)
    }

    @Test("a lighter day keeps today's session and says what changed and why")
    func lighterDay() {
        let lighter = change("deadlift", on: 16, .changed, reason: "Zero sleep")
        let today = resolve(16, [lighter])
        guard case .today = today else {
            Issue.record("got \(today)")
            return
        }
        #expect(HomeSnapshot.note(for: today, changes: [lighter], week: 1) == "Lighter day · Claude: Zero sleep")
    }
}
