import Foundation
import Testing

@testable import Contracts
@testable import Friends

@Suite("Cheers on your workout")
struct CheersTextTests {
    private func workout(_ athlete: String, name: String, date: String, cheeredBy: [CheererRecord] = [])
        -> FriendWorkoutRecord
    {
        FriendWorkoutRecord(
            sessionID: "ses_\(athlete)_\(date)", athleteID: athlete, displayName: athlete == "me" ? "Sam" : "Alex Kim",
            name: name, localDate: date, minutes: 50, lifts: [], cheeredBy: cheeredBy, cheered: false)
    }

    private func tab(_ latest: [FriendWorkoutRecord], mine: [FriendWorkoutRecord]? = nil) -> FriendsTabRecord {
        FriendsTabRecord(
            people: [
                FriendRecord(athleteID: "me", displayName: "Sam", me: true),
                FriendRecord(athleteID: "alex", displayName: "Alex Kim", me: false),
            ],
            latest: latest, mine: mine, strength: [])
    }

    @Test("names who cheered your newest workout, and offers their own newest to cheer back")
    func cheered() throws {
        let alex = CheererRecord(athleteID: "alex", displayName: "Alex Kim")
        let theirs = workout("alex", name: "Lower A", date: "2026-12-20")
        let cheers = try #require(
            CheersText(
                tab([workout("me", name: "Push day", date: "2026-12-21", cheeredBy: [alex]), theirs]),
                today: "2026-12-21"))
        #expect(cheers.line == "Alex cheered Push day")
        #expect(cheers.faces.map(\.displayName) == ["Alex Kim"])
        #expect(cheers.backs.first?.workout == theirs)
    }

    @Test("the lifter's own workouts come on their own list, since latest holds only friends")
    func ownList() throws {
        let alex = CheererRecord(athleteID: "alex", displayName: "Alex Kim")
        let theirs = workout("alex", name: "Lower A", date: "2026-12-20")
        let mine = workout("me", name: "Push day", date: "2026-12-21", cheeredBy: [alex])
        let cheers = try #require(CheersText(tab([theirs], mine: [mine]), today: "2026-12-21"))
        #expect(cheers.line == "Alex cheered Push day")
        #expect(cheers.backs.first?.workout == theirs)
    }

    @Test("old cheers, or none, say nothing")
    func quiet() {
        let alex = CheererRecord(athleteID: "alex", displayName: "Alex Kim")
        #expect(
            CheersText(tab([workout("me", name: "Push", date: "2026-12-10", cheeredBy: [alex])]), today: "2026-12-21")
                == nil)
        #expect(CheersText(tab([workout("me", name: "Push", date: "2026-12-21")]), today: "2026-12-21") == nil)
    }
}
