import Foundation
import Testing

@testable import History

@Suite("Month summary")
struct MonthSummaryTests {
    let november = DateComponents(calendar: .current, year: 2026, month: 11, day: 1).date ?? .now

    @Test("this month reads its days and this week's")
    func thisMonth() {
        let summary = MonthSummary(days: 9, week: 2, month: .now)
        #expect(summary.count == "9")
        #expect(summary.unit == "days")
        #expect(summary.detail == "this month · 2 this week")
    }

    @Test("a week with no day yet isn't counted out loud")
    func quietWeek() {
        let summary = MonthSummary(days: 5, week: 0, month: .now)
        #expect(summary.detail == "this month")
        #expect(summary.spoken == "5 days this month")
    }

    @Test("a month gone by names itself; one day is singular")
    func pastMonth() {
        let summary = MonthSummary(days: 1, week: nil, month: november)
        #expect(summary.unit == "day")
        #expect(summary.detail == "in November")
        #expect(summary.spoken == "1 day in November")
    }
}
