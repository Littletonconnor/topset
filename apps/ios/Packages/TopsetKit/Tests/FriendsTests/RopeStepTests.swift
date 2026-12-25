import DesignSystem
import Foundation
import Testing

@testable import Contracts
@testable import Friends

@Suite("A finished workout on the rope")
struct RopeStepTests {
    private let monday = "2026-12-21"

    private func step(_ mine: (Int, Int), _ theirs: (Int, Int), own: OwnWeek) -> RopeStep? {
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
        return RopeStep(
            ChallengesRecord(invites: [], running: [challenge], past: [], trophies: []),
            tab: FriendsTabRecord(people: [], latest: [], strength: []), own: own, monday: monday,
            today: "2026-12-24")
    }

    @Test("pulls from before this workout, and says whom it passed and what is left")
    func passed() throws {
        let step = try #require(step((14, 52), (18, 45), own: OwnWeek(sets: 31, newestSets: 17)))
        #expect(step.before.me.sets?.done == 14)
        #expect(step.after.me.sets?.done == 31)
        #expect(step.title == "You pulled ahead of Riley")
        #expect(step.detail(today: "2026-12-24") == "21 sets to go · 3 days left")
    }

    @Test("sets past the plan still show it being finished")
    func finished() throws {
        let step = try #require(step((52, 52), (45, 45), own: OwnWeek(sets: 58, newestSets: 12)))
        #expect(step.before.me.sets?.done == 46)
        #expect(step.title == "You finished your plan")
        #expect(step.detail(today: "2026-12-24") == "3 days left")
    }

    @Test("still behind says who is ahead")
    func behind() {
        #expect(step((10, 52), (40, 45), own: OwnWeek(sets: 12, newestSets: 12))?.title == "Riley’s pulling ahead")
    }
}
