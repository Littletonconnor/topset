import Activities
import Foundation
import Testing

@testable import Widgets

struct WidgetTextTests {
    @Test func printsPoundsAndChanges() {
        #expect(WidgetText.pounds(244.6) == "245 lb")
        #expect(WidgetText.change(15.2) == "+15 lb")
        #expect(WidgetText.change(-5) == "−5 lb")
        #expect(WidgetText.change(0.3) == nil)
        #expect(WidgetText.change(nil) == nil)
    }

    @Test func shortensTonnageOverAThousand() {
        #expect(WidgetText.tonnage(840) == "840 lb")
        #expect(WidgetText.tonnage(18_450) == "18.5k lb")
        #expect(WidgetText.tonnage(12_000) == "12k lb")
    }

    @Test func countsSessionsAgainstThePlan() {
        let week = WidgetSnapshot.Week(done: 2, target: 4, tonnageLb: 0, trained: [])
        #expect(WidgetText.sessions(week) == "2 of 4")
        #expect(WidgetText.sessions(WidgetSnapshot.Week(done: 3, target: nil, tonnageLb: 0, trained: [])) == "3")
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
