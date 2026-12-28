import Contracts
import CoreGraphics
import Store
import Testing

@testable import Home

/// The Start held above the tab bar.
extension TodayCardTests {
    @MainActor
    @Test("a Start is held in reach only while the card's own is below the page and there is a workout to start")
    func holdsStart() {
        let day = ProgramDay(dayKey: "a", name: "Upper", weekday: nil, prescriptions: ["pull-up"].map(slot))
        #expect(TodayCard.holdsStart(.today(day: day, week: 3), isBelow: true))
        #expect(!TodayCard.holdsStart(.today(day: day, week: 3), isBelow: false))
        #expect(!TodayCard.holdsStart(.noProgram, isBelow: true))
        #expect(TodayActions.isBelow(802, foot: 800) && !TodayActions.isBelow(800.5, foot: 800))
    }
}
