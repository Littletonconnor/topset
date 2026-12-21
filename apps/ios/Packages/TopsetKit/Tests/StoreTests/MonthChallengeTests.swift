import Testing

@testable import Store

@Suite("Your month's challenge")
struct MonthChallengeTests {
    @Test("sizes from the months before: the average, one more, or three more")
    func sizes() throws {
        let before = [10, 12, 14]
        #expect(MonthChallenge(before: before, done: 0, daysInMonth: 31, size: .easy)?.target == 12)
        #expect(MonthChallenge(before: before, done: 0, daysInMonth: 31, size: .challenging)?.target == 13)
        #expect(MonthChallenge(before: before, done: 0, daysInMonth: 31, size: .stretch)?.target == 15)
    }

    @Test("never under 4 days or past the month, and needs a month before")
    func bounds() {
        #expect(MonthChallenge(before: [1], done: 0, daysInMonth: 30, size: .easy)?.target == 4)
        #expect(MonthChallenge(before: [29, 30, 30], done: 0, daysInMonth: 28, size: .stretch)?.target == 28)
        #expect(MonthChallenge(before: [], done: 3, daysInMonth: 30, size: .easy) == nil)
        #expect(MonthChallenge(before: [8], done: 9, daysInMonth: 30, size: .challenging)?.reached == true)
    }
}
