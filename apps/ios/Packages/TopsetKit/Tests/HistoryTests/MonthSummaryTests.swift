import Foundation
import Testing

@testable import History

@Suite("Month summary")
struct MonthSummaryTests {
    @Test("this month counts its days and this week's")
    func thisMonth() {
        let summary = MonthSummary(trained: 9, when: .now(week: 2, isNew: false))
        #expect([summary.count, summary.unit, summary.detail] == ["9", "days", "2 this week"])
        #expect(MonthSummary(trained: 1, when: .now(week: 0, isNew: false)).unit == "day")
        #expect(MonthSummary(trained: 1, when: .now(week: 0, isNew: false)).detail == nil)
    }

    @Test("a new lifter reads what will show here")
    func new() {
        let summary = MonthSummary(trained: 0, when: .now(week: 0, isNew: true))
        #expect(summary.count == nil)
        #expect(summary.unit == "No workouts yet")
        #expect(summary.detail == "Workouts you finish show here.")
    }

    @Test("a month gone by says how many more days than the one before, and nothing about fewer")
    func past() {
        #expect(MonthSummary(trained: 13, when: .past(before: 10, month: "October")).detail == "3 more than October")
        #expect(MonthSummary(trained: 10, when: .past(before: 10, month: "October")).detail == "Same as October")
        #expect(MonthSummary(trained: 4, when: .past(before: 10, month: "October")).detail == nil)
        #expect(MonthSummary(trained: 4, when: .past(before: 0, month: "October")).detail == nil)
        #expect(MonthSummary(trained: 0, when: .past(before: 9, month: "October")).unit == "No workouts")
    }

    @Test("a month ahead counts what the program plans")
    func ahead() {
        let summary = MonthSummary(trained: 0, when: .ahead(planned: 13, weekly: 3))
        #expect([summary.count, summary.unit, summary.detail] == ["13", "days", "Planned, 3 a week"])
        #expect(MonthSummary(trained: 0, when: .ahead(planned: 0, weekly: 0)).unit == "Nothing planned yet")
    }
}
