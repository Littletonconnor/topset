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

    @Test("a finished week counts sets of each plan, and one from before sets its days, then its points")
    func scores() {
        var line = result(.week, .won).members[0]
        #expect(ChallengeText.resultScore(line, kind: .week) == "240 points")
        line.trained = 3
        line.planned = 4
        #expect(ChallengeText.resultScore(line, kind: .week) == "3 of 4 days")
        (line.sets, line.plannedSets) = (38, 52)
        #expect(ChallengeText.resultScore(line, kind: .week) == "38 of 52 sets")
    }

    @Test("a result is named by what it was, then who it was with")
    func what() {
        #expect(ChallengeText.what(result(.week, .won)) == "Tug of war with Ben")
        #expect(ChallengeText.what(result(.miles, .won)) == "Walks and runs with Ben")
        #expect(ChallengeText.what(result(.duel, .won)) == "Raise the bar with Ben")
    }

    @Test("a result says who won what")
    func outcomes() {
        #expect(ChallengeText.outcome(result(.week, .won)) == "You won the challenge")
        #expect(ChallengeText.outcome(result(.duel, .lost)) == "Ben won the challenge")
        #expect(ChallengeText.outcome(result(.leagueWeek, .tied)) == "Tied the race week")
        #expect(ChallengeText.outcome(result(.goal, .won)) == "Goal reached")
        #expect(ChallengeText.outcome(result(.miles, .lost)) == "Ben won the challenge")
        #expect(ChallengeText.outcome(result(.milesGoal, .lost)) == "Miles goal missed")
    }

    @Test("runs read as distance, with the share of a usual week when evened")
    func distances() {
        #expect(ChallengeText.ran(metres: 8046.72, ofUsual: nil, unit: .pounds) == "5 mi")
        #expect(ChallengeText.ran(metres: 5000, ofUsual: 62.4, unit: .kilograms) == "5 km · 62% of usual")
        #expect(ChallengeKind.both.isPair)
        #expect(ChallengeKind.miles.friends == 1...9)
        #expect(ChallengeKind.milesGoal.friends == 1...29)
    }

    @Test("a start within the week is its weekday, a later one its date, and one over waits as ended")
    func timing() {
        let timing = { ChallengeText.timing(startsOn: $0, endsOn: $1, today: "2026-12-24") }
        #expect(timing("2026-12-28", "2027-01-03") == "Starts Monday")
        #expect(timing("2027-01-04", "2027-01-10") == "Starts Jan 4")
        #expect(timing("2026-12-18", "2026-12-24") == "Ends today")
        #expect(timing("2026-12-17", "2026-12-23") == "Ended")
    }

    @Test("points and tenths drop what isn't needed")
    func numbers() {
        #expect(ChallengeText.points(1) == "1 point")
        #expect(ChallengeText.tenth(2.0) == "2")
        #expect(ChallengeText.tenth(3.14) == "3.1")
    }
}
