import Activities
import Foundation
import Testing

@testable import Widgets

struct WidgetSnapshotWeekTests {
    @Test func aNewWeekAfterTheProgramHasNothingLeftToDo() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/Chicago"))
        let monday = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 7)))
        let next = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 9)))
        let week = WidgetSnapshot.Week(
            done: 4, target: 4, trained: [true], planned: [true], start: monday, plates: ["Squat"])
        var snapshot = WidgetSnapshot(writtenAt: monday, next: nil, week: week, lifts: [], finishedOn: "2026-12-14")
        #expect(snapshot.week(at: monday, calendar: calendar) == week)
        let after = snapshot.week(at: next, calendar: calendar)
        #expect(after.done == 0 && after.target == nil && after.planned.isEmpty)
        snapshot.finishedOn = nil
        #expect(snapshot.week(at: next, calendar: calendar).target == 4)
    }
}
