import Foundation
import Testing

@testable import Widgets

struct SnapshotProviderTests {
    private func calendar() throws -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/Chicago"))
        return calendar
    }

    @Test func redrawsAtTheNextMidnight() throws {
        let calendar = try calendar()
        let now = try #require(
            calendar.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: 23, minute: 40)))
        let midnight = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 12)))
        #expect(SnapshotProvider.nextDay(after: now, calendar: calendar) == midnight)
        #expect(SnapshotProvider.moments(from: now, calendar: calendar) == [now])
    }

    @Test func redrawsWhenTheLightChanges() throws {
        let calendar = try calendar()
        let now = try #require(
            calendar.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: 9, minute: 15)))
        let hours = SnapshotProvider.moments(from: now, calendar: calendar).map { calendar.component(.hour, from: $0) }
        #expect(hours == [9, 17, 20])
    }
}
