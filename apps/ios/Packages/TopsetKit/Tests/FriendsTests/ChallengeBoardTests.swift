import Contracts
import Testing

@testable import Friends

@MainActor
@Suite("Challenge board")
struct ChallengeBoardTests {
    @Test("a miles race opens on its places; a miles duel and a miles goal keep the member list")
    func whichKindsDraw() {
        #expect(ChallengeBoard.draws(.milesRace))
        #expect(ChallengeBoard.draws(.league))
        #expect(!ChallengeBoard.draws(.miles))
        #expect(!ChallengeBoard.draws(.milesGoal))
    }
}
