import DesignSystem
import Foundation
import Store
import Testing

@testable import Friends

@Suite("A month as pins")
struct RecapPinsTests {
    private func date(_ month: Int, _ day: Int) -> Date {
        DateComponents(calendar: .iso, year: 2026, month: month, day: day).date ?? .now
    }

    private func recap(_ period: RecapPeriod, _ parts: [TrainingRecap.Part]) -> TrainingRecap {
        TrainingRecap(period: period, days: 4, daysBefore: 0, parts: parts, workouts: 4, newBests: 1, lifts: [])
    }

    @Test("a week names its first day, the month once, with a plate for each day and gold for a new best")
    func weeks() {
        let recap = recap(
            .month(date(11, 1)),
            [.init(start: date(11, 2), days: 3, best: 1), .init(start: date(11, 9), days: 0)])
        #expect(
            RecapPins.pins(recap) == [
                .init(
                    id: "Week of Nov 2", label: "Nov 2", done: 3, best: 1,
                    spoken: "Week of Nov 2, 3 days, 1 with a new best"),
                .init(id: "Week of Nov 9", label: "9", done: 0, spoken: "Week of Nov 9, no workouts"),
            ])
        #expect(RecapPins.note(recap) == "A plate for each day. Gold had a new best.")
    }

    @Test("a year's pins are its months, and gold is only named once there is some")
    func year() {
        let recap = recap(.year(date(1, 1)), [.init(start: date(1, 1), days: 11)])
        #expect(RecapPins.pins(recap) == [.init(id: "January", label: "J", done: 11, spoken: "January, 11 days")])
        #expect(RecapPins.note(recap) == "A plate for each day.")
    }
}
