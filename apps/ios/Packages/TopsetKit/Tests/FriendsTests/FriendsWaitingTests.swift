import Foundation
import Testing

@testable import Contracts
@testable import DesignSystem
@testable import Friends

@MainActor
@Suite("What friends have waiting")
struct FriendsWaitingTests {
    private func item(
        _ kind: ChallengeResultRecord.Kind, _ outcome: ChallengeOutcome, friend: ChallengeOutcome
    ) -> WaitingItem {
        var me = ResultMemberRecord(athleteID: "me", displayName: "Sam", me: true, score: 0, outcome: outcome)
        var zia = ResultMemberRecord(athleteID: "zia", displayName: "Zia Ray", me: false, score: 0, outcome: friend)
        (me.metres, zia.metres) = (outcome == .won ? 16_000 : 8000, 14_000)
        return .result(
            ChallengeResultRecord(
                challengeID: "chl_1", kind: kind, exerciseID: nil, from: "2026-12-21", to: "2026-12-27",
                outcome: outcome, trophies: [], members: [me, zia]), colors: [:]
        ) {}
    }

    /// Who is in the cup; nil where the picture is not one.
    private func inCup(_ item: WaitingItem) -> [String]? {
        guard case .winners(_, let winners, _) = item.picture else { return nil }
        return winners
    }

    @Test("a friend's win names them and by how much, with them in the cup")
    func lost() {
        let item = item(.miles, .lost, friend: .won)
        #expect(item.title == "Zia won Walks and runs")
        #expect(item.detail == "by \(FriendsText.distance(6000, tenths: true))")
        #expect(inCup(item) == ["zia"])
    }

    @Test("your own win says against whom, with you in the cup")
    func mine() {
        let item = item(.miles, .won, friend: .lost)
        #expect(item.title == "You won Walks and runs")
        #expect(item.detail == "against Zia")
        #expect(inCup(item) == ["me"])
    }

    @Test("a game the one friend in it won says who once, in the title")
    func lostGame() {
        let item = item(.ball, .lost, friend: .won)
        #expect(item.title == "Zia won Pass the ball")
        #expect(item.detail.isEmpty)
        #expect(inCup(item) == ["zia"])
    }

    @Test("one won together has everyone in the cup, and one nobody won has the friend it was with")
    func together() {
        let won = item(.sun, .won, friend: .won)
        #expect(won.title == "You kept the sun up")
        #expect(won.detail == "with Zia")
        #expect(inCup(won) == ["me", "zia"])
        let lost = item(.sun, .lost, friend: .lost)
        #expect(lost.detail == "with Zia")
        guard case .face = lost.picture else {
            Issue.record("The picture is not the friend")
            return
        }
    }
}
