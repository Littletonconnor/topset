import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("What you and a friend did together")
struct YouAndFriendTests {
    @Test("who won what, and nothing before the first")
    func challenges() {
        let words = { (won: Int, lost: Int, tied: Int) in
            YouAndFriend.challenges(HeadToHeadRecord(won: won, lost: lost, tied: tied), against: "Maya")
        }
        #expect(YouAndFriend.challenges(nil, against: "Maya") == nil)
        #expect(words(0, 0, 0) == nil)
        #expect(words(3, 2, 0) == "You won 3, Maya won 2")
        #expect(words(3, 2, 1) == "You won 3, Maya won 2. Tied once")
        #expect(words(0, 0, 2) == "Tied 2 times")
    }

    @Test("a friend's page opens the challenges between just the two of you")
    func between() {
        func result(_ others: [String], several: Bool) -> ChallengeResultRecord {
            let members = (["me"] + others).map {
                ResultMemberRecord(athleteID: $0, displayName: $0, me: $0 == "me", score: 1, outcome: .won)
            }
            return ChallengeResultRecord(
                challengeID: "c", kind: .week, exerciseID: nil, from: "2026-12-14", to: "2026-12-20", outcome: .won,
                trophies: [], members: members, several: several)
        }
        #expect(result(["maya"], several: false).isBetween("maya"))
        #expect(!result(["jo"], several: false).isBetween("maya"))
        #expect(!result(["maya", "jo"], several: true).isBetween("maya"))
    }
}
