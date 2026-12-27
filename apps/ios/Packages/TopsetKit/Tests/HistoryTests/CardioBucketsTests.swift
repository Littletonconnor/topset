import Foundation
import Testing

@testable import History

@Suite("What each bar of a cardio chart covers")
struct CardioBucketsTests {
    /// Thursday, Dec 24, 2026.
    private let today = "2026-12-24"

    private func buckets(_ span: CardioSpan, first: String = "2020-01-01") -> CardioBuckets {
        CardioBuckets(span, today: today, first: first)
    }

    @Test("a week is Monday to Sunday, against the whole week before")
    func week() {
        let week = buckets(.week)
        #expect(week.all.map(\.label) == ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"])
        #expect(week.all.first?.id == "2026-12-21" && week.length == .day)
        #expect(week.before == "2026-12-14"..<"2026-12-21")
    }

    @Test("a month is the last 30 days, ending today")
    func month() {
        let month = buckets(.month)
        #expect(month.all.count == 30)
        #expect(month.all.first?.id == "2026-11-25" && month.all.last?.id == today)
        #expect(month.all.compactMap(\.label) == ["Dec 1", "Dec 8", "Dec 15", "Dec 22"])
        #expect(month.before == "2026-10-26"..<"2026-11-25")
    }

    @Test("six months are 26 weeks, against the same ones a year ago")
    func sixMonths() {
        let half = buckets(.sixMonths)
        #expect(half.all.count == 26 && half.length == .week)
        #expect(half.all.first?.id == "2026-06-29" && half.all.last?.id == "2026-12-21")
        #expect(half.all.compactMap(\.label) == ["Jul", "Aug", "Sep", "Oct", "Nov", "Dec"])
        #expect(half.all.last?.name == "Dec 21–27")
        #expect(half.before == "2025-06-30"..<"2025-12-29")
    }

    @Test("a year is twelve months, this one named")
    func year() {
        let year = buckets(.year)
        #expect(year.all.first?.id == "2026-01-01" && year.all.last?.end == "2027-01-01")
        #expect(year.all.compactMap(\.label).joined(separator: " ") == "J F M A M J J A S O N Dec")
        #expect(year.before == "2025-01-01"..<"2026-01-01")
        #expect(CardioBuckets(.year, today: "2026-03-05", first: "").all.first?.id == "2025-04-01")
    }

    @Test("all of it is weeks, then months, then years as it grows")
    func all() {
        let new = buckets(.all, first: "2026-12-02")
        #expect(new.all.map(\.id) == ["2026-11-30", "2026-12-07", "2026-12-14", "2026-12-21"])
        let months = buckets(.all, first: "2025-06-10")
        #expect(months.length == .month && months.all.count == 19 && months.all.first?.id == "2025-06-01")
        #expect(months.all.compactMap(\.label).count <= 7 && months.all.last?.label == "Dec")
        let years = buckets(.all, first: "2015-03-01")
        #expect(years.length == .year && years.all.count == 12)
        #expect(years.all.compactMap(\.label) == ["2016", "2018", "2020", "2022", "2024", "2026"])
        #expect(years.before == nil)
    }

    @Test("every day of a span is in one bar", arguments: CardioSpan.allCases)
    func whole(span: CardioSpan) {
        let all = buckets(span, first: "2026-02-10").all
        for (bucket, next) in zip(all, all.dropFirst()) { #expect(bucket.end == next.id) }
        #expect(all.count { $0.holds(today) } == 1)
    }
}
