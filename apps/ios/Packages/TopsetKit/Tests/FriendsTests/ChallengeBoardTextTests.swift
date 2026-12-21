import Foundation
import Testing

@testable import Contracts
@testable import Friends

@Suite("Challenge boards")
struct ChallengeBoardTextTests {
    private func member(_ name: String, me: Bool = false, _ edit: (inout ChallengeMemberRecord) -> Void = { _ in })
        -> ChallengeMemberRecord
    {
        var member = ChallengeMemberRecord(
            athleteID: "ath_\(name)", displayName: name, me: me, state: .joined, score: nil, gainPct: nil,
            level: nil, trained: nil, planned: nil)
        edit(&member)
        return member
    }

    private func challenge(_ kind: ChallengeKind, _ members: [ChallengeMemberRecord]) -> ChallengeRecord {
        ChallengeRecord(
            id: "c", kind: kind, exerciseID: nil, startsOn: "2026-12-01", endsOn: "2026-12-31", state: .running,
            invitedBy: members[0].athleteID, canPause: false, members: members)
    }

    @Test("a workouts duel compares each share of its own plan")
    func week() {
        let week = challenge(
            .week,
            [
                member("Ana", me: true) {
                    $0.trained = 3
                    $0.planned = 5
                },
                member("Riley Park") {
                    $0.trained = 1
                    $0.planned = 4
                },
            ])
        let share: Double? = ChallengeBoardText.share(week.members[0])
        #expect(share.map { ChallengeBoardText.percent($0) } == "60%")
        #expect(ChallengeBoardText.weekLine(week) == "Riley 25% · more of your own plan wins")
        #expect(ChallengeBoardText.days(week.members[1]) == "1 of 4 days")
    }

    @Test("a lift duel reads each level and gain, and the friend's multiple")
    func duel() {
        let duel = challenge(
            .duel,
            [
                member("Ana", me: true) {
                    $0.score = 1.6
                    $0.gainPct = 2.1
                    $0.level = "intermediate"
                },
                member("Riley") { $0.score = 1.1 },
            ])
        #expect(ChallengeBoardText.duelLine(duel) == "Riley 1.1× · the bigger multiple wins")
        #expect(ChallengeBoardText.duelRow(duel.members[0]) == "Intermediate · ↑2.1%")
    }

    @Test("a race shows the top 3, then the reader and the people either side, with a gap between")
    func places() {
        #expect(ChallengeBoardText.shownPlaces(count: 12, mine: 6) == ([0, 1, 2, nil, 5, 6, 7] as [Int?]))
        #expect(ChallengeBoardText.shownPlaces(count: 12, mine: 3) == ([0, 1, 2, 3, 4] as [Int?]))
        #expect(ChallengeBoardText.shownPlaces(count: 12, mine: 11) == ([0, 1, 2, nil, 10, 11] as [Int?]))
        #expect(ChallengeBoardText.shownPlaces(count: 2, mine: 1) == ([0, 1] as [Int?]))
        #expect(ChallengeBoardText.shownPlaces(count: 30, mine: nil) == ([0, 1, 2] as [Int?]))
    }

    @Test("a race's place reads as an ordinal with the gap to the person above")
    func race() {
        let race = challenge(
            .league,
            [
                member("Ana", me: true) { $0.score = 300 }, member("Maya") { $0.score = 340 },
                member("Ben") { $0.score = 200 },
            ])
        #expect(ChallengeBoardText.standings(race).map(\.displayName) == ["Maya", "Ana", "Ben"])
        #expect(ChallengeBoardText.raceLine(race) == "40 points behind Maya")
        let places: [Int] = [1, 2, 3, 4, 11, 12, 21]
        let ordinals: [String] = places.map { ChallengeBoardText.ordinal($0) }
        #expect(ordinals == ["1st", "2nd", "3rd", "4th", "11th", "12th", "21st"])
    }

    @Test("a goal adds everyone's days and says what is left")
    func together() {
        let goal = challenge(
            .goal,
            [
                member("Ana", me: true) {
                    $0.trained = 14
                    $0.planned = 20
                },
                member("Maya") {
                    $0.trained = 86
                    $0.planned = 140
                },
            ])
        let sums = ChallengeBoardText.together(goal)
        #expect(sums.all == 100)
        #expect(sums.mine == 14)
        #expect(sums.target == 160)
        #expect(ChallengeBoardText.toGo(goal) == "60 days to go")
        #expect(ChallengeBoardText.elapsed(goal, today: "2026-12-31") == 1.0)
        #expect(ChallengeBoardText.elapsed(goal, today: "2026-11-30") == 0.0)
    }
}
