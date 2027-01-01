import Foundation
import Testing

@testable import Contracts
@testable import Friends

@Suite("Past challenges")
struct PastRacesTests {
    private func result(
        _ kind: ChallengeResultRecord.Kind, _ outcome: ChallengeOutcome, to: String, with friend: String = "ath_Jo"
    ) -> ChallengeResultRecord {
        let theirs: ChallengeOutcome = outcome == .won ? .lost : outcome == .lost ? .won : .tied
        return ChallengeResultRecord(
            challengeID: "chl_\(to)", kind: kind, exerciseID: nil, from: to, to: to, outcome: outcome, trophies: [],
            members: [
                ResultMemberRecord(
                    athleteID: "ath_Me", displayName: "Sam", me: true, score: 0, gainPct: nil, outcome: outcome),
                ResultMemberRecord(
                    athleteID: friend, displayName: "Jo", me: false, score: 0, gainPct: nil, outcome: theirs),
            ])
    }

    private func challenges(
        _ trophies: [TrophyCountRecord], _ past: [ChallengeResultRecord] = []
    ) -> ChallengesRecord {
        var record = ChallengesRecord.empty
        (record.trophies, record.past) = (trophies, past)
        return record
    }

    @Test("a cup for each kind won, the most first, and what is given along the way counts as no win")
    func cups() {
        let past = PastRaces(
            challenges([
                .init(kind: .planKept, count: 9), .init(kind: .duelWon, count: 1), .init(kind: .milesWon, count: 2),
                .init(kind: .weekWon, count: 4), .init(kind: .pushUpsWon, count: 1),
            ]))
        #expect(past.cups.map(\.kind) == [.weekWon, .milesWon, .duelWon, .pushUpsWon])
        #expect(past.won == 8)
        #expect(past.wonLine == "challenges won")
        #expect(past.extras.map(\.kind) == [.planKept])
        #expect(PastRaces(challenges([.init(kind: .weekWon, count: 1)])).wonLine == "challenge won")
    }

    @Test("results stand under the month they ended, each month with how many the lifter won")
    func months() {
        let past = PastRaces(
            challenges(
                [],
                [
                    result(.miles, .won, to: "2026-12-20"), result(.week, .lost, to: "2026-12-13"),
                    result(.duel, .tied, to: "2026-11-29"),
                ]))
        #expect(past.months.map(\.name) == ["December 2026", "November 2026"])
        #expect(past.months.map(\.tally) == ["You won 1 of 2", nil])
        #expect(past.months.flatMap(\.rows).map(\.isWon) == [true, false, false])
        #expect(past.cups.isEmpty)
    }

    @Test("a friend's page counts only the ones between the two of you, and their cups")
    func withFriend() {
        let record = challenges(
            [.init(kind: .weekWon, count: 4)],
            [
                result(.miles, .won, to: "2026-12-20"), result(.miles, .won, to: "2026-12-06"),
                result(.week, .lost, to: "2026-12-13"), result(.week, .won, to: "2026-12-13", with: "ath_Maya"),
            ])
        let past = PastRaces(record, with: "ath_Jo")
        #expect(past.cups == [.init(kind: .milesWon, count: 2)])
        #expect(past.won == 2)
        #expect(past.wonLine == "of 3 won")
        #expect(past.months.flatMap(\.rows).count == 3)
        #expect(PastRaces(record, with: "ath_Maya").wonLine == "challenge won")
    }
}
