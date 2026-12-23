import Foundation
import Testing

@testable import Activities

@Suite("Widget snapshot week")
struct WidgetSnapshotTests {
    @Test("the bar empties once the week is over, before the app has written the new one")
    func current() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/Chicago"))
        let monday = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 7)))
        let next = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 14)))
        let week = WidgetSnapshot.Week(done: 1, target: 3, trained: [true], start: monday, plates: ["Squat"])
        #expect(week.current(at: next.addingTimeInterval(-60), calendar: calendar) == week)
        let empty = week.current(at: next, calendar: calendar)
        #expect(empty.done == 0)
        #expect(empty.target == 3)
        #expect(empty.plates == nil)
    }
}
