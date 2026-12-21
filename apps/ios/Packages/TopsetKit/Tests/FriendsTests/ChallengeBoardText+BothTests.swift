import Foundation
import Testing

@testable import Contracts
@testable import Friends

@Suite("Week together board")
struct ChallengeBoardTextBothTests {
    private func member(_ name: String, me: Bool = false, trained: Int, planned: Int) -> ChallengeMemberRecord {
        ChallengeMemberRecord(
            athleteID: "ath_\(name)", displayName: name, me: me, state: .joined, score: nil, gainPct: nil,
            level: nil, trained: trained, planned: planned)
    }

    private func week(_ members: [ChallengeMemberRecord]) -> ChallengeRecord {
        ChallengeRecord(
            id: "c", kind: .both, exerciseID: nil, startsOn: "2026-12-14", endsOn: "2026-12-20",
            state: .running, invitedBy: members[0].athleteID, canPause: false, members: members)
    }

    @Test("the board counts the days left between you and names who the week waits on")
    func line() {
        let open = week([member("Ana", me: true, trained: 3, planned: 3), member("Alex Kim", trained: 2, planned: 3)])
        #expect(ChallengeBoardText.bothToGo(open) == "1 day to go")
        #expect(ChallengeBoardText.bothLine(open) == "Alex has 2 of 3 days. You have 3 of 3.")
        #expect(ChallengeBoardText.kept(open.members[0]))
        #expect(!ChallengeBoardText.kept(open.members[1]))

        let done = week([member("Ana", me: true, trained: 4, planned: 3), member("Alex Kim", trained: 3, planned: 3)])
        #expect(ChallengeBoardText.bothToGo(done) == "You both kept your plans")
    }

    @Test("a plan with no days is never kept")
    func empty() {
        #expect(!ChallengeBoardText.kept(member("Ana", trained: 0, planned: 0)))
    }
}
