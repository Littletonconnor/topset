import Foundation
import Testing

@testable import Contracts
@testable import Friends

@Suite("Challenge board trails")
struct ChallengeBoardTrailTests {
    private func member(_ name: String, me: Bool = false, _ edit: (inout ChallengeMemberRecord) -> Void = { _ in })
        -> ChallengeMemberRecord
    {
        var member = ChallengeMemberRecord(
            athleteID: "ath_\(name)", displayName: name, me: me, state: .joined, score: nil, gainPct: nil,
            level: nil, trained: nil, planned: nil)
        edit(&member)
        return member
    }

    private func challenge(_ kind: ChallengeKind, _ members: [ChallengeMemberRecord], ends: String = "2026-12-31")
        -> ChallengeRecord
    {
        ChallengeRecord(
            id: "c", kind: kind, exerciseID: nil, startsOn: "2026-12-01", endsOn: ends, state: .running,
            invitedBy: members[0].athleteID, canPause: false, members: members)
    }

    @Test("a workouts duel's week runs Monday to Sunday with trained days, today and days ahead")
    func weekDays() {
        let ana = member("Ana", me: true) { $0.days = ["2026-12-21", "2026-12-23"] }
        let days: [ChallengeBoardText.WeekDay] = ChallengeBoardText.weekDays(ana, today: "2026-12-23")
        let letters: [String] = days.map(\.letter)
        let trained: [Bool] = days.map(\.trained)
        let ahead: [Bool] = days.map(\.ahead)
        let todays: [Int] = days.indices.filter { days[$0].today }
        #expect(letters == ["M", "T", "W", "T", "F", "S", "S"])
        #expect(trained == [true, false, true, false, false, false, false])
        #expect(ahead == [false, false, false, true, true, true, true])
        #expect(todays == [2])
    }

    @Test("a lift duel climbs from nothing, one point a week")
    func climb() {
        let ana = member("Ana", me: true) {
            $0.gainWeeks = [0.5, 1.25]
            $0.level = "intermediate"
        }
        let gains: [Double] = ChallengeBoardText.climb(ana).map(\.gain)
        let weeks: [Double] = ChallengeBoardText.climb(ana).map(\.week)
        #expect(gains == [0, 0.5, 1.25])
        #expect(weeks == [0, 1, 2])
        #expect(ChallengeBoardText.usualLabel(ana) == "Usual for Intermediate")
        let fourWeeks = challenge(.duel, [ana], ends: "2026-12-28")
        #expect(ChallengeBoardText.weeks(fourWeeks) == 4)
    }

    @Test("a league's season ranks points, then weeks won, and keeps the reader in view")
    func season() {
        let league = challenge(
            .league,
            [
                member("Ana", me: true) {
                    $0.weeksWon = 0
                    $0.seasonPoints = 400
                },
                member("Ben") {
                    $0.weeksWon = 1
                    $0.seasonPoints = 500
                },
                member("Cy") {
                    $0.weeksWon = 1
                    $0.seasonPoints = 900
                },
                member("Dee") {
                    $0.weeksWon = 0
                    $0.seasonPoints = 600
                },
                member("Eve") {
                    $0.weeksWon = 0
                    $0.seasonPoints = 450
                },
            ])
        let table = ChallengeBoardText.season(league)
        let order: [String] = table.map(\.displayName)
        let shown: [String] = ChallengeBoardText.seasonShown(table).map(\.displayName)
        #expect(order == ["Cy", "Dee", "Ben", "Eve", "Ana"])
        #expect(shown == ["Cy", "Dee", "Ben", "Ana"])
        #expect(ChallengeBoardText.seasonLine(table[2]) == "1 week won · 500 points")
    }

    @Test("a group goal names who trained today, the reader left out")
    func trainedToday() {
        let goal = challenge(
            .goal,
            [
                member("Ana", me: true) { $0.days = ["2026-12-23"] },
                member("Maya Lee") { $0.days = ["2026-12-23"] },
                member("Riley") { $0.days = ["2026-12-22"] },
                member("Sam") { $0.days = ["2026-12-23"] },
                member("Theo") { $0.days = ["2026-12-23"] },
            ])
        let trained = ChallengeBoardText.trainedToday(goal, today: "2026-12-23")
        let names: [String] = trained.map(\.displayName)
        #expect(names == ["Maya Lee", "Sam", "Theo"])
        #expect(ChallengeBoardText.names(trained) == "Maya, Sam and 1 more")
        #expect(ChallengeBoardText.names(Array(trained.prefix(2))) == "Maya and Sam")
        #expect(ChallengeBoardText.names(Array(trained.prefix(1))) == "Maya")
    }
}
