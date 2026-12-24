import Foundation
import Testing

@testable import Contracts
@testable import Friends

@Suite("Counts for, on Workout complete")
struct CountsForTextTests {
    private func member(_ name: String, me: Bool = false, _ plan: (trained: Int, planned: Int), days: [String]? = nil)
        -> ChallengeMemberRecord
    {
        var member = ChallengeMemberRecord(
            athleteID: "ath_\(name)", displayName: name, me: me, state: .joined, score: nil, gainPct: nil,
            level: nil, trained: plan.trained, planned: plan.planned)
        member.days = days
        return member
    }

    private func challenge(_ id: String, _ kind: ChallengeKind, _ members: [ChallengeMemberRecord])
        -> ChallengeRecord
    {
        ChallengeRecord(
            id: id, kind: kind, exerciseID: nil, startsOn: "2026-12-15", endsOn: "2026-12-21", state: .running,
            invitedBy: members[0].athleteID, canPause: false, members: members)
    }

    private func all(_ running: [ChallengeRecord]) -> ChallengesRecord {
        ChallengesRecord(invites: [], running: running, past: [], trophies: [])
    }

    @Test("a week together adds today's day when the server hasn't counted it yet, never past the plan")
    func week() {
        let together = challenge(
            "a", .both,
            [
                member("Ana", me: true, (2, 4), days: ["2026-12-15", "2026-12-16"]),
                member("Alex", (2, 4)),
            ])
        let rows = CountsForText.rows(all([together]), today: "2026-12-18")
        #expect(rows == [.init(id: "a", title: "Week together with Alex", detail: "You 3 of 4, Alex 2 of 4 so far")])
        let counted = challenge(
            "b", .both,
            [
                member("Ana", me: true, (4, 4), days: ["2026-12-18"]),
                member("Alex", (1, 3)),
            ])
        #expect(
            CountsForText.rows(all([counted]), today: "2026-12-18").first?.detail == "You 4 of 4, Alex 1 of 3 so far")
    }

    @Test("a goal together reads as the group's days, with the one this workout added")
    func goal() {
        let goal = challenge(
            "g", .goal,
            [member("Ana", me: true, (10, 16), days: []), member("Ben", (30, 36))])
        #expect(
            CountsForText.rows(all([goal]), today: "2026-12-18").first?.detail == "41 of 52 days together · you added 1"
        )
    }

    @Test("a climb, one lift, miles and challenges outside today are left out, and two rows at most")
    func leftOut() {
        let duel = challenge(
            "d", .duel, [member("Ana", me: true, (0, 0)), member("Ben", (0, 0))])
        let climb = challenge("w", .week, [member("Ana", me: true, (1, 3)), member("Ben", (0, 3))])
        let leagues = (1...3).map {
            challenge("l\($0)", .league, [member("Ana", me: true, (1, 3), days: [])])
        }
        let rows = CountsForText.rows(all([duel, climb] + leagues), today: "2026-12-18")
        #expect(rows.map(\.id) == ["l1", "l2"])
        #expect(rows.first?.detail == "You 2 of 3 days so far")
        #expect(CountsForText.rows(all(leagues), today: "2026-12-22").isEmpty)
    }
}
