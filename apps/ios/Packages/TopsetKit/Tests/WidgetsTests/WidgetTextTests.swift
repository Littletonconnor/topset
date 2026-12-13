import Activities
import Foundation
import Testing

@testable import Widgets

struct WidgetTextTests {
    @Test func printsPoundsAndChanges() {
        #expect(WidgetText.figure(lift(e1rm: 244.6, change: 15.2)) == "245")
        #expect(WidgetText.change(lift(e1rm: 245, change: 15.2)) == "+15 lb")
        #expect(WidgetText.change(lift(e1rm: 245, change: -5)) == "−5 lb")
        #expect(WidgetText.change(lift(e1rm: 245, change: 0.3)) == nil)
        #expect(WidgetText.change(lift(e1rm: 245, change: nil)) == nil)
    }

    @Test func printsKilogramsForAKilogramLifter() {
        let lift = lift(e1rm: 220.462_262_185, change: 11.023_113_109, unit: "kg")
        #expect(WidgetText.figure(lift) == "100")
        #expect(WidgetText.change(lift) == "+5 kg")
        #expect(lift.unitSymbol == "kg")
    }

    private func lift(e1rm: Double, change: Double?, unit: String? = nil) -> WidgetSnapshot.Lift {
        WidgetSnapshot.Lift(
            id: "back-squat", name: "Back Squat", shortName: "Squat", e1rmLb: e1rm, changeLb: change, history: [],
            unit: unit)
    }

    @Test func countsSessionsAgainstThePlan() {
        let week = WidgetSnapshot.Week(done: 2, target: 4, trained: [])
        #expect(WidgetText.sessions(week) == "2 of 4")
        #expect(WidgetText.sessions(WidgetSnapshot.Week(done: 3, target: nil, trained: [])) == "3")
    }

    @Test func namesTheDayOfTheNextSession() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/Chicago"))
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: 9)))
        let today = WidgetSnapshot.Session(
            name: "Push A", localDate: "2026-12-11", detail: "", week: nil, exercises: [])
        var monday = today
        monday.localDate = "2026-12-14"
        #expect(WidgetText.when(today, now: now, calendar: calendar) == "Today")
        #expect(WidgetText.when(monday, now: now, calendar: calendar) == "Monday")
        #expect(LocalDateText.string(for: now, calendar: calendar) == "2026-12-11")
    }
}
