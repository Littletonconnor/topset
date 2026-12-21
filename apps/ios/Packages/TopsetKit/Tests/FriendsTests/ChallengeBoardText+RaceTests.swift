import Foundation
import Testing
import Training

@testable import Contracts
@testable import Friends

@Suite("Miles race board")
struct ChallengeBoardTextRaceTests {
    private let mile = 1609.344

    private func member(_ name: String, me: Bool = false, total: Double, week: Double = 0) -> ChallengeMemberRecord {
        var member = ChallengeMemberRecord(
            athleteID: "ath_\(name)", displayName: name, me: me, state: .joined, score: week, gainPct: nil,
            level: nil, trained: nil, planned: nil)
        member.metres = week
        member.totalM = total
        return member
    }

    private func race(_ members: [ChallengeMemberRecord]) -> ChallengeRecord {
        ChallengeRecord(
            id: "c", kind: .milesRace, exerciseID: nil, startsOn: "2026-12-14", endsOn: "2027-01-10",
            state: .running, invitedBy: members[0].athleteID, canPause: false, members: members)
    }

    @Test("a miles race ranks distance over the race, and says how far the next place is")
    func table() {
        let behind = race([
            member("Ana", me: true, total: 10 * mile, week: 3 * mile),
            member("Maya Lee", total: 12 * mile),
            member("Ben", total: 4 * mile),
        ])
        let order: [String] = ChallengeBoardText.raceTable(behind).map(\.displayName)
        #expect(order == ["Maya Lee", "Ana", "Ben"])
        #expect(ChallengeBoardText.raceGap(behind, unit: .pounds) == "2 mi behind Maya")
        #expect(ChallengeBoardText.raceWeek(behind.members[0], unit: .pounds) == "This week 3 mi")

        let ahead = race([member("Ana", me: true, total: 12 * mile), member("Ben", total: 9 * mile)])
        #expect(ChallengeBoardText.raceGap(ahead, unit: .pounds) == "Ahead by 3 mi")
        let level = race([member("Ana", me: true, total: 5 * mile), member("Ben", total: 5 * mile)])
        #expect(ChallengeBoardText.raceGap(level, unit: .pounds) == "Level with Ben")
    }

    @Test("a miles race is a running group kind of up to 30 people")
    func kind() {
        #expect(!ChallengeKind.milesRace.isPair)
        #expect(ChallengeKind.milesRace.friends == 1...29)
        #expect(ChallengeText.kindName(.milesRace) == "Miles race")
        #expect(ChallengeGuide.length(.milesRace) == "4 weeks")
        #expect(ChallengeText.trophyName(.milesRaceWon) == "Miles race won")
    }
}
