import Testing

@testable import Store

@Suite("Your month's challenge")
struct MonthChallengeTests {
    @Test("asks one day more than the average of the months before")
    func target() {
        #expect(MonthChallenge(before: [10, 12, 14], done: 0, daysInMonth: 31)?.target == 13)
    }

    @Test("never under 4 days or past the month, and needs a month before")
    func bounds() {
        #expect(MonthChallenge(before: [1], done: 0, daysInMonth: 30)?.target == 4)
        #expect(MonthChallenge(before: [28, 28, 28], done: 0, daysInMonth: 28)?.target == 28)
        #expect(MonthChallenge(before: [], done: 3, daysInMonth: 30) == nil)
        #expect(MonthChallenge(before: [8], done: 9, daysInMonth: 30)?.reached == true)
    }
}
