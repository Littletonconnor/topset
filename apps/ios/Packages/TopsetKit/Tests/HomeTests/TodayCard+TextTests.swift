import Testing

@testable import Home

@MainActor
@Suite("The words on Today's card")
struct TodayCardTextTests {
    @Test("a short day name stays on one line, and a long one may wrap")
    func dayName() {
        #expect(TodayCard.whole("Lower A") == "Lower\u{A0}A")
        #expect(TodayCard.whole("Upper Body Strength") == "Upper Body Strength")
    }
}
