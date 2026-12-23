import Foundation
import Store
import Testing

@testable import Contracts
@testable import Friends

@Suite("Challenge rows")
struct ChallengeRowTextTests {
    private func member(_ name: String, me: Bool = false, _ edit: (inout ChallengeMemberRecord) -> Void = { _ in })
        -> ChallengeMemberRecord
    {
        var member = ChallengeMemberRecord(
            athleteID: "ath_\(name)", displayName: name, me: me, state: .joined, score: nil, gainPct: nil,
            level: nil, trained: nil, planned: nil)
        edit(&member)
        return member
    }

    private func challenge(
        _ id: String, _ kind: ChallengeKind, state: ChallengeRecord.State = .running,
        members: [ChallengeMemberRecord]
    ) -> ChallengeRecord {
        ChallengeRecord(
            id: id, kind: kind, exerciseID: nil, startsOn: "2026-12-14", endsOn: "2026-12-20", state: state,
            invitedBy: members[0].athleteID, canPause: false, members: members)
    }

    @Test("a race is named by the friend, and older kinds by what they are")
    func titles() {
        let two = [member("Ana", me: true), member("Ben Cole")]
        #expect(ChallengeRowText.title(challenge("a", .week, members: two)) == "Race with Ben")
        #expect(ChallengeRowText.title(challenge("b", .miles, members: two)) == "Race with Ben")
        #expect(ChallengeRowText.title(challenge("c", .duel, members: two)) == "Lift duel with Ben")
        #expect(
            ChallengeRowText.title(challenge("d", .league, members: two + [member("Cy")]))
                == "12-week race with Ben and 1 more")
        #expect(ChallengeRowText.title(challenge("e", .goal, members: two)) == "Workouts together in December")
    }
}
