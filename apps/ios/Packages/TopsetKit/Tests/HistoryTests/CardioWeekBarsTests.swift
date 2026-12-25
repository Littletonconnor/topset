import Testing
import Training

@testable import History

@MainActor
@Suite("Cardio week bars")
struct CardioWeekBarsTests {
    @Test("a month is named under its first week")
    func months() {
        // Mondays from Oct 5 to Dec 21.
        let mondays = (0..<12).map { LocalDay.adding(7 * $0, to: "2026-10-05") }
        #expect(CardioWeekBars.months(mondays).map(\.week) == [4, 9])
    }
}
