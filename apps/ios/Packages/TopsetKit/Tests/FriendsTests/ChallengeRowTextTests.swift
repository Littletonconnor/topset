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

    @Test("a challenge is named by the friend, and older kinds by what they are")
    func titles() {
        let two = [member("Ana", me: true), member("Ben Cole")]
        #expect(ChallengeRowText.title(challenge("a", .week, members: two)) == "Tug of war with Ben")
        #expect(ChallengeRowText.title(challenge("b", .miles, members: two)) == "Walks and runs with Ben")
        #expect(ChallengeRowText.title(challenge("c", .duel, members: two)) == "Raise the bar with Ben")
        #expect(
            ChallengeRowText.title(challenge("d", .league, members: two + [member("Cy")]))
                == "12-week race with Ben and 1 more")
        #expect(ChallengeRowText.title(challenge("e", .goal, members: two)) == "Workouts together in December")
    }

    @Test("a row says who hasn't answered, and only a running one says how long is left")
    func answers() {
        let mine = member("Ana", me: true)
        let sent = challenge(
            "a", .both, state: .invited, members: [mine, member("Justin Lee") { $0.state = .invited }])
        #expect(ChallengeRowText.stage(sent) == .waiting(["Justin"]))
        #expect(ChallengeRowText.detail(sent, today: "2026-12-16") == "Waiting for Justin")
        #expect(ChallengeRowText.line(sent.members[1], kind: .both) == "Hasn’t answered yet")
        let asked = challenge(
            "b", .both, state: .invited,
            members: [member("Justin Lee"), member("Ana", me: true) { $0.state = .invited }])
        #expect(ChallengeRowText.detail(asked, today: "2026-12-16") == "Justin asked you")
        let on = challenge(
            "c", .both,
            members: [
                member("Ana", me: true) { ($0.trained, $0.planned) = (2, 3) },
                member("Justin Lee") { ($0.trained, $0.planned) = (1, 3) },
            ])
        #expect(ChallengeRowText.detail(on, today: "2026-12-16") == "3 workouts to go together · 4 days left")
        #expect(ChallengeRowText.line(on.members[1], kind: .both) == "1 of 3 workouts")
        #expect(ChallengeRowText.detail(challenge("d", .duel, members: [mine]), today: "2026-12-16") == "4 days left")
    }
}
