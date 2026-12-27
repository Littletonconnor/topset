import Testing

@testable import Contracts
@testable import Friends

@Suite("Challenges on Friends")
struct ChallengesSectionTests {
    @Test("the way to past challenges shows only once one has ended or a trophy is won")
    func past() {
        #expect(!ChallengesRecord.empty.hasPast)
        let trophies = ChallengesRecord(
            invites: [], running: [], past: [], trophies: [TrophyCountRecord(kind: .planKept, count: 1)])
        #expect(trophies.hasPast)
    }
}
