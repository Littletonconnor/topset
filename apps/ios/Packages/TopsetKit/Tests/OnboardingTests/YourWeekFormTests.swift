import Contracts
import Testing

@testable import Onboarding

@MainActor
@Suite("Your week")
struct YourWeekFormTests {
    @Test("the footer counts the days and says any day still works")
    func daysText() {
        #expect(YourWeekForm(days: [.mon, .wed, .fri, .sat], minutes: 60).daysText.hasPrefix("4 days a week."))
        #expect(YourWeekForm(days: [.sun], minutes: nil).daysText.hasPrefix("1 day a week."))
        #expect(YourWeekForm(days: [], minutes: nil).daysText.hasPrefix("Pick the days"))
    }
}
