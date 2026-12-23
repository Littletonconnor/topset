import Foundation
import Testing
import Training

@testable import Contracts
@testable import Friends

@Suite("Challenge text")
struct ChallengeTextTests {
    private func result(_ kind: ChallengeResultRecord.Kind, _ outcome: ChallengeOutcome) -> ChallengeResultRecord {
        ChallengeResultRecord(
            challengeID: "chl_1", kind: kind, exerciseID: nil, from: "2026-12-14", to: "2026-12-20", outcome: outcome,
            trophies: [],
            members: [
                ResultMemberRecord(
                    athleteID: "ath_Ana", displayName: "Ana Ruiz", me: true, score: 240, gainPct: nil,
                    outcome: outcome),
                ResultMemberRecord(
                    athleteID: "ath_Ben", displayName: "Ben Cole", me: false, score: 300, gainPct: nil,
                    outcome: outcome == .won ? .lost : outcome == .lost ? .won : .tied),
            ])
    }

    @Test("a finished race counts days of each plan, and one from before days were kept its points")
    func scores() {
        var line = result(.week, .won).members[0]
        #expect(ChallengeText.resultScore(line, kind: .week) == "240 points")
        line.trained = 3
        line.planned = 4
        #expect(ChallengeText.resultScore(line, kind: .week) == "3 of 4 days")
    }

    @Test("a result is named by what it was, then who it was with")
    func what() {
        #expect(ChallengeText.what(result(.week, .won)) == "Race with Ben")
        #expect(ChallengeText.what(result(.miles, .won)) == "Race with Ben")
        #expect(ChallengeText.what(result(.duel, .won)) == "Lift duel with Ben")
    }

    @Test("a result says who won what")
    func outcomes() {
        #expect(ChallengeText.outcome(result(.week, .won)) == "You won the race")
        #expect(ChallengeText.outcome(result(.duel, .lost)) == "Ben won the lift duel")
        #expect(ChallengeText.outcome(result(.leagueWeek, .tied)) == "Tied the race week")
        #expect(ChallengeText.outcome(result(.goal, .won)) == "Goal reached")
        #expect(ChallengeText.outcome(result(.miles, .lost)) == "Ben won the race")
        #expect(ChallengeText.outcome(result(.milesGoal, .lost)) == "Miles goal missed")
    }

    @Test("runs read as distance, with the share of a usual week when evened")
    func distances() {
        #expect(ChallengeText.ran(metres: 8046.72, ofUsual: nil, unit: .pounds) == "5 mi")
        #expect(ChallengeText.ran(metres: 5000, ofUsual: 62.4, unit: .kilograms) == "5 km · 62% of usual")
        #expect(ChallengeKind.miles.isPair)
        #expect(ChallengeKind.milesGoal.friends == 1...29)
    }

    @Test("the record reads from the reader's side")
    func record() {
        #expect(
            ChallengeText.record(HeadToHeadRecord(won: 4, lost: 3, tied: 0), name: "Alex Kim") == "You lead Alex 4–3")
        #expect(
            ChallengeText.record(HeadToHeadRecord(won: 1, lost: 3, tied: 1), name: "Alex") == "Alex leads 3–1, 1 tied")
        #expect(
            ChallengeText.record(HeadToHeadRecord(won: 2, lost: 2, tied: 0), name: "Alex")
                == "You and Alex are even 2–2")
        #expect(ChallengeText.record(HeadToHeadRecord(won: 0, lost: 0, tied: 0), name: "Alex") == nil)
        #expect(ChallengeText.record(nil, name: "Alex") == nil)
    }

    @Test("points and tenths drop what isn't needed")
    func numbers() {
        #expect(ChallengeText.points(1) == "1 point")
        #expect(ChallengeText.tenth(2.0) == "2")
        #expect(ChallengeText.tenth(3.14) == "3.1")
    }
}
