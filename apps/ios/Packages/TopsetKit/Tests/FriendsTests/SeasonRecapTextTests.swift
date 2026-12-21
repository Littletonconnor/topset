import Foundation
import Testing

@testable import Contracts
@testable import Friends

@Suite("A season's end")
struct SeasonRecapTextTests {
    private func week(_ index: Int, sam: Double, alex: Double, samKept: Bool) -> ChallengeResultRecord {
        let from = String(format: "2026-%02d-01", index + 1)
        return ChallengeResultRecord(
            challengeID: "chl_l", kind: .leagueWeek, exerciseID: nil, from: from, to: from, outcome: .lost,
            trophies: [],
            members: [
                ResultMemberRecord(
                    athleteID: "ath_sam", displayName: "Sam", me: true, score: sam,
                    outcome: sam >= alex ? .won : .lost, trained: samKept ? 4 : 3, planned: 4),
                ResultMemberRecord(
                    athleteID: "ath_alex", displayName: "Alex Kim", me: false, score: alex,
                    outcome: alex >= sam ? .won : .lost, trained: 2, planned: 4),
            ])
    }

    private var season: ChallengeResultRecord {
        ChallengeResultRecord(
            challengeID: "chl_l", kind: .season, exerciseID: nil, from: "2026-01-01", to: "2026-12-01", outcome: .won,
            trophies: [.seasonChampion],
            members: [
                ResultMemberRecord(athleteID: "ath_sam", displayName: "Sam", me: true, score: 3000, outcome: .won),
                ResultMemberRecord(
                    athleteID: "ath_alex", displayName: "Alex Kim", me: false, score: 2000, outcome: .lost),
            ])
    }

    @Test("the best 10 of 12 weeks count, and the awards go to who earned them")
    func recap() throws {
        let past = (0..<12).map { index in
            week(index, sam: index < 2 ? 0 : 300, alex: index < 6 ? 250 : 200, samKept: index >= 2)
        }
        let recap = try #require(SeasonRecapText(season, past: past))
        #expect(recap.members.map(\.name) == ["You", "Alex"])
        let sam = try #require(recap.members.first)
        #expect(sam.counted == [false, false] + Array(repeating: true, count: 10))
        #expect(sam.weeks.first == 0)
        #expect(sam.weeks.last == 1)
        #expect(recap.awards.map(\.name) == ["Most improved", "Most weeks won"])
        #expect(recap.awards.first?.who == "You")
    }

    @Test("only a season with its weeks on the phone has an end page")
    func nothing() {
        #expect(SeasonRecapText(season, past: []) == nil)
        #expect(SeasonRecapText(week(0, sam: 1, alex: 2, samKept: true), past: []) == nil)
    }
}
