import Foundation
import Testing

@testable import History

@Suite("Lifts list")
struct LiftsListTests {
    let calendar = Calendar(identifier: .gregorian)
    var now: Date { DateComponents(calendar: calendar, year: 2026, month: 12, day: 12, hour: 18).date ?? .now }

    private func daysAgo(_ days: Int) -> Date {
        calendar.date(byAdding: .day, value: -days, to: now) ?? now
    }

    @Test("Recent holds the two weeks up to the latest lift")
    func recentWindow() {
        let ids = LiftsList.recentIDs([("squat", daysAgo(1)), ("bench", daysAgo(13)), ("row", daysAgo(20))])
        #expect(ids == ["squat", "bench"])
    }

    @Test("after a break, Recent still shows what was done last")
    func afterBreak() {
        let ids = LiftsList.recentIDs([("squat", daysAgo(40)), ("bench", daysAgo(45)), ("row", daysAgo(70))])
        #expect(ids == ["squat", "bench"])
        #expect(LiftsList.recentIDs([]).isEmpty)
    }

    @Test("the day reads Today, Yesterday, a weekday within the week, then a date")
    func dayText() {
        #expect(LiftListRow.day(now, now: now, calendar: calendar) == "Today")
        #expect(LiftListRow.day(daysAgo(1), now: now, calendar: calendar) == "Yesterday")
        #expect(
            LiftListRow.day(daysAgo(3), now: now, calendar: calendar)
                == daysAgo(3).formatted(.dateTime.weekday(.abbreviated)))
        #expect(
            LiftListRow.day(daysAgo(10), now: now, calendar: calendar)
                == daysAgo(10).formatted(.dateTime.month(.abbreviated).day()))
        #expect(
            LiftListRow.day(daysAgo(400), now: now, calendar: calendar)
                == daysAgo(400).formatted(.dateTime.month(.abbreviated).day().year()))
    }
}
