import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("What New challenge opens on")
struct RacePicksTests {
    private func played(
        _ kind: ChallengeResultRecord.Kind, _ outcome: ChallengeOutcome = .won, to: String = "2026-12-20",
        with friends: [(name: String, outcome: ChallengeOutcome)] = [("Maya Diaz", .lost)]
    ) -> ChallengeResultRecord {
        let me = ResultMemberRecord(athleteID: "me", displayName: "Sam", me: true, score: 0, outcome: outcome)
        let others = friends.map {
            ResultMemberRecord(athleteID: $0.name, displayName: $0.name, me: false, score: 0, outcome: $0.outcome)
        }
        return ChallengeResultRecord(
            challengeID: "chl_\(kind.rawValue)", kind: kind, exerciseID: nil, from: "2026-12-14", to: to,
            outcome: outcome, trophies: [], members: [me] + others)
    }

    @Test("two from each section for someone who has never played one, each saying what you do")
    func new() {
        let picks = RacePicks(past: [])
        #expect(RaceGroup.allCases.map(picks.first) == [[.pushUps, .workouts], [.mile, .distance], [.ball, .bingo]])
        #expect(picks.line(.pushUps) == RaceText.hint(.pushUps))
        #expect(picks.all(.lifting) == RaceGroup.lifting.kinds)
    }

    @Test("the lifter's own come first, the newest before the rest, each once")
    func yours() {
        let picks = RacePicks(past: [
            played(.duel, to: "2026-12-20"), played(.firstMiles, to: "2026-12-13"), played(.week, to: "2026-12-06"),
            played(.duel, .lost, to: "2026-11-29"), played(.hang, to: "2026-11-22"),
        ])
        #expect(picks.first(.lifting) == [.lift, .workouts])
        #expect(picks.first(.cardio) == [.firstMiles, .mile])
        #expect(picks.first(.either) == [.ball, .bingo])
        #expect(picks.all(.lifting) == [.lift, .workouts, .hang, .pushUps, .mostReps, .deck, .match])
        #expect(picks.line(.lift) == "You won, Dec 20", "the last time it was played")
    }

    @Test("a starter already played is not offered twice")
    func once() {
        #expect(RacePicks(past: [played(.week)]).first(.lifting) == [.workouts, .pushUps])
        #expect(RaceGroup.allCases.allSatisfy { Set($0.starters).isSubset(of: $0.kinds) })
    }

    @Test("one played before says who won and when")
    func line() {
        let last = { (result: ChallengeResultRecord) in RacePicks.lastTime(result) }
        #expect(last(played(.duel, .lost, with: [("Maya Diaz", .won)])) == "Maya won, Dec 20")
        #expect(
            last(played(.ball, .lost, with: [("Maya Diaz", .won), ("Jo Park", .won)])) == "Maya and Jo won, Dec 20")
        #expect(last(played(.miles, .tied, with: [("Maya Diaz", .tied)])) == "Tied, Dec 20")
        #expect(last(played(.sun)) == "You did it, Dec 20")
        #expect(last(played(.relay, .lost)) == "Played Dec 20", "nobody won it")
    }
}
