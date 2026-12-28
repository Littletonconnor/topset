import Foundation
import Testing

@testable import Contracts

@Suite("People on a lift and their places")
struct FriendRecordPeopleTests {
    private func person(_ id: String, me: Bool = false, since: Double? = nil, lifts: [String] = []) -> FriendRecord {
        FriendRecord(
            athleteID: id, displayName: "\(id) Chen", me: me,
            friendsSince: since.map(Date.init(timeIntervalSince1970:)),
            week: nil, lifts: lifts)
    }

    @Test("the switch offers friends who train the lift, never the reader or a friend who doesn't")
    func training() {
        let squat = "back-squat"
        let tab = FriendsTabRecord(
            people: [person("me", me: true, lifts: [squat]), person("alex", lifts: [squat]), person("ben")],
            latest: [], strength: [])
        #expect(tab.friends(training: squat).map(\.athleteID) == ["alex"])
        #expect(tab.friends(training: "deadlift").isEmpty)
    }

    @Test("the reader is first, then friends in the order they were added, whatever order they come in")
    func places() {
        let people = [person("new", since: 200), person("me", me: true), person("old", since: 100)]
        #expect(FriendRecord.places(people) == ["me": 0, "old": 1, "new": 2])
    }

    @Test("who joined from a link and a usual week are read, and a copy saved before either still opens")
    func reads() throws {
        let old = #"{"athlete_id": "a", "display_name": "Sam", "me": false}"#
        let new = """
            {"athlete_id": "a", "display_name": "Lifter", "me": false, "joined_you": true, "usual_week_m": 5000}
            """
        let before = try JSONDecoder().decode(FriendRecord.self, from: Data(old.utf8))
        #expect(!before.joinedYou && before.usualWeekM == nil && !before.isUnnamed)
        let after = try JSONDecoder().decode(FriendRecord.self, from: Data(new.utf8))
        #expect(after.joinedYou && after.usualWeekM == 5000 && after.isUnnamed)
    }

    @Test("a first name is the first word")
    func firstName() {
        #expect(person("Riley").firstName == "Riley")
    }
}
