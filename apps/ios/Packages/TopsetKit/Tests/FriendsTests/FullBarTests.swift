import DesignSystem
import Foundation
import Store
import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("The full bar")
struct FullBarTests {
    private let monday = "2026-12-21"

    private func full(planned: Int) -> FullBar? {
        let tab = FriendsTabRecord(
            people: [
                FriendRecord(athleteID: "me", displayName: "Sam", me: true),
                FriendRecord(athleteID: "j", displayName: "Jo Park", me: false),
            ],
            latest: [
                FriendWorkoutRecord(
                    sessionID: "ses_1", athleteID: "j", displayName: "Jo Park", name: "Lower", localDate: "2026-12-22",
                    minutes: 50, lifts: [], cheeredBy: [], cheered: false)
            ],
            week: .init(
                from: monday, planned: planned,
                plates: [
                    .init(athleteID: "me", localDate: "2026-12-21", newBest: true),
                    .init(athleteID: "j", localDate: "2026-12-22"),
                ], distances: [.init(athleteID: "me", metres: 8000)]), strength: [])
        let now = LocalDate.date(from: "2026-12-22") ?? .now
        return FullBar(FriendsWeek(tab: tab, own: OwnWeek(), monday: monday), tab: tab, monday: monday, now: now)
    }

    @Test("says who finished it and who went furthest")
    func finished() throws {
        let bar = try #require(full(planned: 2))
        #expect(bar.last?.line == "Jo put the last plate on")
        #expect(bar.last?.detail == "Lower, Today")
        #expect(bar.furthest?.line == "You went furthest")
        #expect(bar.furthest?.detail == FriendsText.distance(8000))
        #expect(bar.week.bests == 1)
        #expect(bar.id == monday)
    }

    @Test("waits for every planned workout")
    func short() {
        #expect(full(planned: 3) == nil)
    }
}
