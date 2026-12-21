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

    @Test("Home keeps two challenge rows, the one that needs you first, and faces of friends only")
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
        let home = FriendsHome(key: 1, tab: tab, challenges: challenges)
        #expect(home.rows.map(\.id) == ["mine", "run"])
        #expect(home.faces == ["Riley Park"])
        #expect(home.news == "1 friend")
        #expect(FriendsHome.empty.rows.isEmpty)
    }
}
