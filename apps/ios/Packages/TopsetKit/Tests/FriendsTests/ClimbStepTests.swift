import DesignSystem
import Foundation
import Testing

@testable import Contracts
@testable import Friends

@Suite("A finished workout on the climb")
struct ClimbStepTests {
    private let monday = "2026-12-21"

    private func step(_ mine: (Int, Int), _ theirs: (Int, Int), own: OwnWeek) -> ClimbStep? {
        let members = [("me", true, mine), ("r", false, theirs)].map { id, me, sets in
            var member = ChallengeMemberRecord(
                athleteID: id, displayName: me ? "Sam" : "Riley Chen", me: me, state: .joined, score: nil,
                gainPct: nil, level: nil, trained: 1, planned: 3)
            (member.sets, member.plannedSets) = (sets.0, sets.1)
            return member
        }
        let challenge = ChallengeRecord(
            id: "chl_1", kind: .week, exerciseID: nil, startsOn: monday, endsOn: "2026-12-27", state: .running,
            invitedBy: "r", canPause: true, members: members)
        return ClimbStep(
            ChallengesRecord(invites: [], running: [challenge], past: [], trophies: []),
            tab: FriendsTabRecord(people: [], latest: [], strength: []), own: own, monday: monday,
            today: "2026-12-24")
    }

    @Test("climbs from before this workout, and says whom it passed and what is left")
    func passed() throws {
        let step = try #require(step((14, 52), (18, 45), own: OwnWeek(sets: 31, newestSets: 17)))
        #expect(step.before.me.sets?.done == 14)
        #expect(step.after.me.sets?.done == 31)
        #expect(step.title == "You passed Riley")
        #expect(step.detail(today: "2026-12-24") == "21 sets to the top · 3 days left")
    }

    @Test("sets past the plan still show the top being reached")
    func top() throws {
        let step = try #require(step((52, 52), (18, 45), own: OwnWeek(sets: 58, newestSets: 12)))
        #expect(step.before.me.sets?.done == 46)
        #expect(step.title == "You reached the top")
        #expect(step.detail(today: "2026-12-24") == "3 days left")
    }

    @Test("still behind says who is ahead")
    func behind() {
        #expect(step((10, 52), (40, 45), own: OwnWeek(sets: 12, newestSets: 12))?.title == "Riley is ahead of you")
    }
}
