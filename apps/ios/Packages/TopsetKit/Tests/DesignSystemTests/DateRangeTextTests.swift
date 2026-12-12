import DesignSystem
import Foundation
import Testing

@Suite("Date range text")
struct DateRangeTextTests {
    private func date(_ month: Int, _ day: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: month, day: day, hour: 9)) ?? .now
    }

    @Test("a week inside one month names the month once")
    func sameMonth() {
        let text = DateRangeText.days(from: date(12, 7), to: date(12, 13))
        #expect(text == "\(date(12, 7).formatted(.dateTime.month(.abbreviated).day())) – 13")
    }

    @Test("a week across two months names both")
    func twoMonths() {
        let text = DateRangeText.days(from: date(11, 30), to: date(12, 6))
        #expect(text.hasSuffix(date(12, 6).formatted(.dateTime.month(.abbreviated).day())))
    }
}
