import Foundation
import Testing
import Training

@testable import Contracts
@testable import Friends

@Suite("Challenge text")
struct ChallengeTextTests {
    private func member(_ name: String, me: Bool = false, state: ChallengeMemberRecord.State = .joined)
        -> ChallengeMemberRecord
    {
        ChallengeMemberRecord(
            athleteID: "ath_\(name)", displayName: name, me: me, state: state, score: nil, gainPct: nil, level: nil,
            trained: nil, planned: nil)
    }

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

    @Test("an invite names who sent it, or who it waits on")
    func invite() {
        let ana = member("Ana", me: true)
        let ben = member("Ben Cole", state: .invited)
        let mine = ChallengeRecord(
            id: "chl_1", kind: .week, exerciseID: nil, startsOn: "2026-12-15", endsOn: "2026-12-20", state: .invited,
            invitedBy: ana.athleteID, canPause: false, members: [ana, ben])
        #expect(ChallengeText.invite(mine) == "Waiting on Ben to accept")
        var theirs = mine
        theirs.invitedBy = ben.athleteID
        theirs.kind = .goal
        #expect(ChallengeText.invite(theirs) == "Ben challenged you to workouts together")
    }

    @Test("scores read as points, pace or days, never loads")
    func scores() {
        var duel = member("Ana")
        duel.score = 2.06
        duel.gainPct = 3.1
        #expect(ChallengeText.score(duel, kind: .duel) == "↑3.1% · 2.1× usual pace")
        var week = member("Ana")
        week.score = 240
        #expect(ChallengeText.score(week, kind: .week) == "240 points")
        var goal = member("Ana")
        goal.trained = 9
        goal.planned = 12
        #expect(ChallengeText.score(goal, kind: .goal) == "9 of 12 days")
        #expect(ChallengeText.score(member("Ana"), kind: .league) == nil)
    }

    @Test("a result says who won what")
    func outcomes() {
        #expect(ChallengeText.outcome(result(.week, .won)) == "You won the workouts duel")
        #expect(ChallengeText.outcome(result(.duel, .lost)) == "Ben won the lift duel")
        #expect(ChallengeText.outcome(result(.leagueWeek, .tied)) == "Tied the race week")
        #expect(ChallengeText.outcome(result(.goal, .won)) == "Goal reached")
        #expect(ChallengeText.outcome(result(.miles, .lost)) == "Ben won the miles duel")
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
