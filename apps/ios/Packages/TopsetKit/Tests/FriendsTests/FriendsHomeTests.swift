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

    private func challenge(
        _ id: String, state: ChallengeRecord.State, invitedMe: Bool,
        days: (from: String, to: String) = ("2026-12-14", "2026-12-20")
    ) -> ChallengeRecord {
        let me = ChallengeMemberRecord(
            athleteID: "me", displayName: "Sam", me: true, state: invitedMe ? .invited : .joined, score: nil,
            gainPct: nil, level: nil, trained: nil, planned: nil)
        let friend = ChallengeMemberRecord(
            athleteID: "r", displayName: "Riley", me: false, state: invitedMe ? .joined : .invited, score: nil,
            gainPct: nil, level: nil, trained: nil, planned: nil)
        return ChallengeRecord(
            id: id, kind: .week, exerciseID: nil, startsOn: days.from, endsOn: days.to, state: state,
            invitedBy: invitedMe ? "r" : "me", canPause: false, members: [me, friend])
    }

    private func tab() throws -> FriendsTabRecord {
        let people = """
            [{"athlete_id": "me", "display_name": "Sam", "me": true},
             {"athlete_id": "r", "display_name": "Riley Park", "me": false}]
            """
        return try JSONDecoder().decode(
            FriendsTabRecord.self, from: Data(#"{"people": \#(people), "latest": [], "strength": []}"#.utf8))
    }

    @Test("the card's challenge is one under way, never one sent, asked for or still to start")
    func race() throws {
        let home = FriendsHome(
            key: 1, tab: try tab(),
            challenges: ChallengesRecord(
                invites: [
                    challenge("sent", state: .invited, invitedMe: false),
                    challenge("mine", state: .invited, invitedMe: true),
                ],
                running: [
                    challenge("next", state: .running, invitedMe: false, days: ("2026-12-21", "2026-12-27")),
                    challenge("run", state: .running, invitedMe: false),
                ], past: [], trophies: []),
            today: "2026-12-17")
        #expect(home.race?.id == "run")
    }

    private func result(_ kind: ChallengeResultRecord.Kind) -> ChallengeResultRecord {
        ChallengeResultRecord(
            challengeID: "chl_1", kind: kind, exerciseID: nil, from: "2026-12-14", to: "2026-12-20", outcome: .won,
            trophies: [],
            members: [
                ResultMemberRecord(athleteID: "ath_me", displayName: "Sam", me: true, score: 300, outcome: .won),
                ResultMemberRecord(athleteID: "ath_r", displayName: "Riley Park", me: false, score: 0, outcome: .lost),
            ])
    }

    @Test(
        "a result between two waits on Today until it is opened or two weeks old; other kinds only in Past challenges")
    func resultIn() {
        let won = result(.week)
        let challenges = ChallengesRecord(invites: [], running: [], past: [result(.goal), won], trophies: [])
        #expect(FriendsHome.unseen(challenges, seen: [], today: "2026-12-21") == won)
        let lift = ChallengesRecord(invites: [], running: [], past: [result(.duel)], trophies: [])
        #expect(FriendsHome.unseen(lift, seen: [], today: "2026-12-21")?.kind == .duel)
        #expect(FriendsHome.unseen(challenges, seen: [won.id], today: "2026-12-21") == nil)
        #expect(FriendsHome.unseen(challenges, seen: [], today: "2027-01-10") == nil)
    }
}
