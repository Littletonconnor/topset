import Contracts
import Testing

@testable import Friends

@Suite("What the leaderboard says")
struct LeaderTextTests {
    private let maya = LeaderboardSample.leaders([LeaderboardSample.leader("Sam"), LeaderboardSample.leader("Maya")])
        .people[1]

    @Test("says how far off the next one up is, and how far ahead the lifter is")
    func gaps() {
        #expect(LeaderText.trophies(.open) == "Win the first trophy")
        #expect(LeaderText.trophies(.behind(2, maya)) == "2 to catch Maya")
        #expect(LeaderText.trophies(.ahead(2, of: maya)) == "You’re 2 ahead of Maya")
        #expect(LeaderText.trophies(.level(with: maya)) == "You and Maya are level")
        #expect(LeaderText.trophiesInFull(.behind(1, maya)) == "1 trophy to catch Maya")
        #expect(LeaderText.trophiesInFull(.ahead(2, of: maya)) == "You’re 2 trophies ahead of Maya")
        #expect(LeaderText.weeks(.behind(1, maya)) == "1 week behind Maya")
        #expect(LeaderText.weeks(.ahead(3, of: maya)) == "3 weeks ahead of Maya")
    }

    @Test("counts the trophy just won")
    func newest() {
        #expect(LeaderText.newest(1) == "Your first trophy")
        #expect(LeaderText.newest(7) == "Your 7th trophy")
        #expect(LeaderText.newest(22) == "Your 22nd trophy")
    }

    @Test("names whoever keeps days private")
    func hidden() {
        #expect(LeaderText.hidden([], "days") == nil)
        #expect(LeaderText.hidden([maya], "days") == "Maya keeps days private")
    }
}
