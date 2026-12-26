import Foundation
import Testing

@testable import Store

@Suite("A day in a line")
struct DayTextTests {
    @Test(
        "near days go by name, the rest by date",
        arguments: [
            ("2026-12-26", "today"), ("2026-12-25", "yesterday"), ("2026-12-27", "tomorrow"),
            ("2026-12-28", "Monday"), ("2026-12-21", "Monday"), ("2027-01-04", "Jan 4"), ("soon", "soon"),
        ])
    func when(day: String, says: String) {
        let now = LocalDate.date(from: "2026-12-26")?.addingTimeInterval(12 * 3600) ?? .now
        #expect(DayText.when(day, now: now) == says)
    }
}
