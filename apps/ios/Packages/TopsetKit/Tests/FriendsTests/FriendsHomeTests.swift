import Foundation
import Testing

@testable import Contracts
@testable import Friends

@Suite("Friends on Home")
struct FriendsHomeTests {
    @Test("the invite card waits for a second finished workout, and never returns once closed or with a friend")
    func invite() {
        #expect(!FriendsHome.showsInvite(hasFriends: false, closed: false, finished: 0))
        #expect(!FriendsHome.showsInvite(hasFriends: false, closed: false, finished: 1))
        #expect(FriendsHome.showsInvite(hasFriends: false, closed: false, finished: 2))
        #expect(!FriendsHome.showsInvite(hasFriends: false, closed: true, finished: 2))
        #expect(!FriendsHome.showsInvite(hasFriends: true, closed: false, finished: 2))
    }

    private func challenge(_ id: String, state: ChallengeRecord.State, invitedMe: Bool) -> ChallengeRecord {
        let me = ChallengeMemberRecord(
            athleteID: "me", displayName: "Sam", me: true, state: invitedMe ? .invited : .joined, score: nil,
            gainPct: nil, level: nil, trained: nil, planned: nil)
        let friend = ChallengeMemberRecord(
            athleteID: "r", displayName: "Riley", me: false, state: invitedMe ? .joined : .invited, score: nil,
            gainPct: nil, level: nil, trained: nil, planned: nil)
        return ChallengeRecord(
            id: id, kind: .week, exerciseID: nil, startsOn: "2026-12-14", endsOn: "2026-12-20", state: state,
            invitedBy: invitedMe ? "r" : "me", canPause: false, members: [me, friend])
    }

    private func group(_ state: ClubRecord.State, id: String = "clb_1") -> ClubRecord {
        ClubRecord(
            id: id, name: "Dawn milers", state: state, invitedBy: state == .invited ? "Ana Ruiz" : nil,
            canEditGoal: false, month: "2026-12", goalM: 40_000, metres: 12_000, members: [], months: [])
    }

    @Test("a monthly group sits with the challenges: an invite needs you, a joined one runs to its month's end")
    func groups() {
        let running = challenge("run", state: .running, invitedMe: false)
        let challenges = ChallengesRecord(invites: [], running: [running], past: [], trophies: [])
        let groups = ClubsRecord(clubs: [group(.joined), group(.invited, id: "clb_2")])
        #expect(ChallengeItem.ordered(challenges, groups).map(\.id) == ["clb_2", "run", "clb_1"])
        #expect(!ChallengeItem.isEmpty(.empty, groups))
        #expect(ChallengeItem.isEmpty(.empty, .empty))
    }

    @Test(
        "the Challenges row counts what's running and names the soonest, and is on Today only for an invite or a result"
    )
    func rows() throws {
        let people = """
            [{"athlete_id": "me", "display_name": "Sam", "me": true},
             {"athlete_id": "r", "display_name": "Riley Park", "me": false}]
            """
        let tab = try JSONDecoder().decode(
            FriendsTabRecord.self, from: Data(#"{"people": \#(people), "latest": [], "strength": []}"#.utf8))
        let challenges = ChallengesRecord(
            invites: [
                challenge("sent", state: .invited, invitedMe: false),
                challenge("mine", state: .invited, invitedMe: true),
            ],
            running: [challenge("run", state: .running, invitedMe: false)], past: [], trophies: [])
        let home = FriendsHome(
            key: 1, tab: tab, challenges: challenges, groups: ClubsRecord(clubs: [group(.joined)]), today: "2026-12-17")
        #expect(home.challenges == "2 running · Workouts duel with Riley · 3 days left")
        #expect(home.needsYou == 1)
        #expect(home.showsChallenges)

        let one = FriendsHome(
            key: 2, tab: tab, challenges: ChallengesRecord(invites: [], running: [running()], past: [], trophies: []),
            groups: .empty, today: "2026-12-20")
        #expect(one.challenges == "Workouts duel with Riley · Ends today")
        #expect(!one.showsChallenges, "a race that needs nothing stays on Friends")
        let invited = FriendsHome(
            key: 3, tab: tab,
            challenges: ChallengesRecord(
                invites: [challenge("mine", state: .invited, invitedMe: true)], running: [], past: [], trophies: []),
            groups: .empty, today: "2026-12-17")
        #expect(invited.challenges == "1 invite waiting")
        let none = FriendsHome(key: 4, tab: tab, challenges: .empty, groups: .empty, today: "2026-12-17")
        #expect(none.challenges == "A duel with one friend, or a group")
        #expect(none.needsYou == 0)
    }

    private func running() -> ChallengeRecord { challenge("run", state: .running, invitedMe: false) }
}

extension FriendsHomeTests {
    @Test("a result that just came in leads the Challenges row until it is opened")
    func resultIn() {
        let result = ChallengeResultRecord(
            challengeID: "chl_1", kind: .week, exerciseID: nil, from: "2026-12-14", to: "2026-12-20", outcome: .won,
            trophies: [],
            members: [
                ResultMemberRecord(athleteID: "ath_me", displayName: "Sam", me: true, score: 300, outcome: .won),
                ResultMemberRecord(athleteID: "ath_r", displayName: "Riley Park", me: false, score: 0, outcome: .lost),
            ])
        let challenges = ChallengesRecord(invites: [], running: [], past: [result], trophies: [])
        let fresh = FriendsHome(key: 5, tab: .empty, challenges: challenges, groups: .empty, today: "2026-12-21")
        #expect(fresh.challenges == "Your workouts duel with Riley is in")
        #expect(fresh.showsChallenges)
        let opened = FriendsHome(
            key: 6, tab: .empty, challenges: challenges, groups: .empty, today: "2026-12-21", seen: [result.id])
        #expect(opened.challenges == "A duel with one friend, or a group")
    }
}
