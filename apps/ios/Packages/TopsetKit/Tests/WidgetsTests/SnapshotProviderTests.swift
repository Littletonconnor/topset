import Foundation
import Testing

@testable import Widgets

struct SnapshotProviderTests {
    @Test func redrawsAtTheNextMidnight() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/Chicago"))
        let now = try #require(
            calendar.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: 23, minute: 40)))
        let midnight = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 12)))
        #expect(SnapshotProvider.nextDay(after: now, calendar: calendar) == midnight)
    }
}
