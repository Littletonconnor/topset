import DesignSystem
import Foundation
import Testing

@testable import Contracts
@testable import Friends
@testable import Store

@MainActor
@Suite("Who a finished challenge's cup went to")
struct TrophyWonTests {
    private func record(
        _ kind: ChallengeResultRecord.Kind, _ outcome: ChallengeOutcome, friend: ChallengeOutcome
    ) -> ChallengeResultRecord {
        var me = ResultMemberRecord(athleteID: "me", displayName: "Sam", me: true, score: 0, outcome: outcome)
        var zia = ResultMemberRecord(athleteID: "zia", displayName: "Zia Ray", me: false, score: 0, outcome: friend)
        (me.metres, zia.metres) = (outcome == .won ? 16_000 : 8000, 14_000)
        return ChallengeResultRecord(
            challengeID: "chl_1", kind: kind, exerciseID: nil, from: "2026-12-21", to: "2026-12-27", outcome: outcome,
            trophies: outcome == .won ? [.milesWon] : [], members: [me, zia])
    }

    private func won(_ record: ChallengeResultRecord) -> TrophyWon? {
        RaceResult(record, past: [record], colors: [:]).flatMap(TrophyWon.init)
    }

    @Test("a friend's win puts them in the cup, says by how much and how often they have won")
    func lost() throws {
        let page = try #require(won(record(.miles, .lost, friend: .won)))
        #expect(page.title == "Zia won")
        #expect(page.detail == "by \(FriendsText.distance(6000, tenths: true))")
        #expect(page.who == "Walks and runs")
        #expect(page.tally == "Zia’s first win against you")
        #expect(page.winners.map(\.id) == ["zia"])
        #expect(page.mark == TrophyKind.milesWon.mark)
        #expect(!page.isMine)
    }

    @Test("your own win has you in it")
    func mine() throws {
        let page = try #require(won(record(.miles, .won, friend: .lost)))
        #expect(page.title == "You won")
        #expect(page.who == "Walks and runs against Zia")
        #expect(page.winners.map(\.id) == ["me"])
        #expect(page.isMine)
    }

    @Test("one won together has everyone in it, and a tie or a sun gone down has no cup")
    func others() {
        #expect(won(record(.sun, .won, friend: .won))?.winners.count == 2)
        #expect(won(record(.miles, .tied, friend: .tied)) == nil)
        #expect(won(record(.sun, .lost, friend: .lost)) == nil)
    }

    @Test("every challenge gives a cup of its own")
    func cups() {
        #expect(Set(Race.Kind.allCases.compactMap(TrophyKind.init)).count == Race.Kind.allCases.count)
    }

    @Test("opens by itself while new, once, and only when somebody won")
    func opens() {
        let result = record(.miles, .lost, friend: .won)
        let state = FriendsState(at: .now)
        state.apply(ChallengesRecord(invites: [], running: [], past: [result], trophies: []))
        #expect(ResultWatch.result(in: state, today: "2026-12-28") == result.id)
        #expect(ResultWatch.result(in: state, today: "2027-02-01") == nil)
        state.markSeen([result.id])
        #expect(ResultWatch.result(in: state, today: "2026-12-28") == nil)
        let tie = FriendsState(at: .now)
        tie.apply(
            ChallengesRecord(invites: [], running: [], past: [record(.miles, .tied, friend: .tied)], trophies: []))
        #expect(ResultWatch.result(in: tie, today: "2026-12-28") == nil)
        #expect(ResultWatch.isOpen(since: .now))
        #expect(!ResultWatch.isOpen(since: .now.addingTimeInterval(-60)))
    }

    @Test("a result a late walk turned round is news again")
    func turned() {
        let result = record(.miles, .lost, friend: .won)
        let after = record(.miles, .won, friend: .lost)
        let past = { ChallengesRecord(invites: [], running: [], past: [$0], trophies: []) }
        let state = FriendsState(at: .now)
        state.markSeen([result.id])
        state.forgetTurned(from: past(result), to: past(result))
        #expect(state.seenResults == [result.id])
        state.forgetTurned(from: past(result), to: past(after))
        #expect(state.seenResults.isEmpty)
    }
}
