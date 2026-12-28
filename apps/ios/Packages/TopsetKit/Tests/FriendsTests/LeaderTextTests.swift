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
        #expect(LeaderText.trophies(.behind(2, maya)) == "2 trophies to catch Maya")
        #expect(LeaderText.trophies(.ahead(2, of: maya)) == "2 trophies ahead of Maya")
        #expect(LeaderText.trophies(.level(with: maya)) == "You and Maya are tied")
        #expect(LeaderText.trophies(.behind(1, maya)) == "1 trophy to catch Maya")
    }

    @Test("under what a view ranks: since when, then how the lifter stands")
    func lines() {
        #expect(LeaderText.trophiesLine(.behind(2, maya)) == "All time · 2 more to catch Maya")
        #expect(LeaderText.trophiesLine(.open) == "Win one to take the lead")
        #expect(LeaderText.weeksLine(.ahead(3, of: maya)) == "Last 13 weeks · 3 ahead of Maya")
        #expect(LeaderText.weeksLine(.open) == "Finish this week to go first")
        #expect(LeaderText.weeksLine(nil) == "Days are private")
        #expect(LeaderText.bestsLine(.behind(15, maya)) == "Last 3 months · 15 more to catch Maya")
        #expect(LeaderText.bestsLine(.level(with: maya)) == "Last 3 months · You and Maya are tied")
        #expect(LeaderText.recordsLine([]) == "Set the first record")
    }

    @Test("over the records, whose they are")
    func records() throws {
        let mine = try LeaderboardSample.board(.lift, [("Sam", 332), ("Jo", 267)], exerciseID: "back-squat")
        #expect(LeaderText.recordsLine([mine]) == "Last 3 months · You hold the squat record")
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
