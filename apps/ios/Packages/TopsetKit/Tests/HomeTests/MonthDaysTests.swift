import Foundation
import Testing

@testable import Home

@MainActor
@Suite("Month days")
struct MonthDaysTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles") ?? .gmt
        calendar.locale = Locale(identifier: "en_US")
        return calendar
    }

    private func date(_ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: 15)) ?? .distantPast
    }

    @Test("counts days trained, not a streak: rest days in between change nothing")
    func countsDays() {
        let lifted: Set = [
            "2026-12-03", "2026-12-07", "2026-12-08", "2026-12-09", "2026-12-11", "2026-12-12", "2026-12-13",
        ]
        let month = MonthDays(back: 0, now: date(12, 13), trainedOn: lifted, calendar: calendar)
        #expect(month.name == "Dec")
        #expect(month.trained == 7)
        #expect(month.days.count == 31)
        #expect(month.days.filter(\.isToday).map(\.number) == [13])
        #expect(month.days.first(where: \.isFuture)?.number == 14)
    }

    @Test("days before the month and after it are left out")
    func onlyThisMonth() {
        let lifted: Set = ["2026-11-30", "2026-12-01", "2027-01-01"]
        let month = MonthDays(back: 0, now: date(12, 13), trainedOn: lifted, calendar: calendar)
        #expect(month.trained == 1)
    }

    @Test("the 1st sits under its weekday, Monday first")
    func leading() {
        // 1 December 2026 is a Tuesday; 1 November 2026 a Sunday.
        #expect(MonthDays(back: 0, now: date(12, 13), trainedOn: [], calendar: calendar).leading == 1)
        let november = MonthDays(back: 1, now: date(12, 13), trainedOn: [], calendar: calendar)
        #expect(november.name == "Nov")
        #expect(november.leading == 6)
        #expect(november.days.allSatisfy { !$0.isFuture && !$0.isToday })
    }

    @Test("compares with the same days of last month, and says nothing when last month had no training")
    func comparison() {
        func month(_ back: Int, _ days: [Int]) -> MonthDays {
            let month = back == 0 ? 12 : 11
            let lifted = Set(days.map { String(format: "2026-%02d-%02d", month, $0) })
            return MonthDays(back: back, now: date(12, 13), trainedOn: lifted, calendar: calendar)
        }
        let december = month(0, [1, 2, 3])
        #expect(MonthDays.comparison(this: december, last: month(1, [])) == nil)
        #expect(MonthDays.comparison(this: december, last: month(1, [4])) == "2 ahead of November")
        #expect(MonthDays.comparison(this: december, last: month(1, [4, 5, 6])) == "Same as November by now")
        #expect(MonthDays.comparison(this: december, last: month(1, [4, 5, 6, 7])) == "1 behind November")
        // Days of last month later than today don't count against this one.
        #expect(MonthDays.comparison(this: december, last: month(1, [4, 20, 21, 22])) == "2 ahead of November")
    }
}
