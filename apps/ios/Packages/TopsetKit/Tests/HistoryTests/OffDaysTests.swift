import Foundation
import Store
import Testing

@testable import History

@Suite("Off days in History")
struct OffDaysTests {
    private func day(_ number: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: number)) ?? .now
    }

    private var december: DateInterval {
        let january = Calendar.current.date(from: DateComponents(year: 2027, month: 1, day: 1)) ?? .now
        return DateInterval(start: day(1), end: january)
    }

    private func change(_ key: String, on number: Int, _ kind: DatedChange.Kind, _ summary: String) -> DatedChange {
        DatedChange(
            week: 1, dayKey: key, name: key.capitalized, plannedOn: day(number), kind: kind, summary: summary,
            reason: "Sick", author: "Claude")
    }

    @Test("lists each changed day on its date with why, oldest first")
    func rows() {
        let offDays = OffDays(
            [change("upper", on: 17, .rest, "Rest day"), change("lower", on: 15, .changed, "Lighter day")],
            in: december)
        #expect(offDays.rows.map(\.name) == ["Lower", "Upper"])
        #expect(offDays.rows.first?.reason == "Claude: Sick")
    }

    @Test("rings the days taken off: rest days and the day a session moved away from")
    func restKeys() {
        let offDays = OffDays(
            [
                change("upper", on: 17, .rest, "Rest day"),
                change("lower", on: 18, .moved(day(19)), "Moved to Sat, Dec 19"),
                change("push", on: 15, .changed, "Lighter day"),
            ],
            in: december)
        #expect(offDays.restKeys == ["2026-12-17", "2026-12-18"])
    }

    @Test("leaves out days in another month")
    func otherMonth() {
        let earlier = DatedChange(
            week: 1, dayKey: "upper", name: "Upper", plannedOn: day(1).addingTimeInterval(-86_400), kind: .rest,
            summary: "Rest day")
        #expect(OffDays([earlier], in: december).rows.isEmpty)
    }
}
