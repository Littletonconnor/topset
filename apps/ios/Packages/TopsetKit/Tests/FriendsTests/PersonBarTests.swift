import DesignSystem
import Foundation
import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("One person's bar")
struct PersonBarTests {
    private let monday = "2026-12-21"

    private func bar(_ days: [String], planned: Int?, me: Bool = false) -> PersonBar {
        let person = FriendRecord(
            athleteID: "r", displayName: "Riley Chen", me: me, friendsSince: nil,
            week: FriendWeekRecord(trained: days.count, planned: planned))
        return PersonBar(person, plates: days.map { .init(athleteID: "r", localDate: $0) }, color: .red)
    }

    private func workout(_ date: String, _ name: String, metres: Double? = nil) -> FriendWorkoutRecord {
        FriendWorkoutRecord(
            sessionID: "ses_\(date)", athleteID: "r", displayName: "Riley Chen", name: name, localDate: date,
            minutes: 50, metres: metres, lifts: [], cheeredBy: [], cheered: false)
    }

    private func tab(_ latest: [FriendWorkoutRecord]) -> FriendsTabRecord {
        FriendsTabRecord(people: [], latest: latest, strength: [])
    }

    @Test("counts against their own plan, and says what is left until it is full")
    func counts() {
        let short = bar(["2026-12-21"], planned: 3)
        #expect(short.count == "1 of 3")
        #expect(short.countOfWorkouts == "1 of 3 workouts")
        #expect(short.left == "2 to go by Sunday")
        #expect(!short.isFull)
        let full = bar(["2026-12-21", "2026-12-22"], planned: 2)
        #expect(full.isFull)
        #expect(full.left == nil)
    }

    @Test("with no plan it counts workouts and is never full")
    func unplanned() {
        let bar = bar(["2026-12-21"], planned: nil)
        #expect(bar.countOfWorkouts == "1 workout")
        #expect(bar.left == nil)
        #expect(!bar.isFull)
        #expect(bar.room > bar.done)
    }

    @Test("a line for each day lifted, named where they share it, without walks or last week")
    func days() {
        let latest = [
            workout("2026-12-23", "Legs"), workout("2026-12-22", "Walk", metres: 3000), workout("2026-12-21", "Push"),
            workout("2026-12-20", "Pull"),
        ]
        let days = PersonDay.all(
            bar(["2026-12-21", "2026-12-22"], planned: 2), tab: tab(latest), own: OwnWeek(), monday: monday)
        #expect(days.map(\.date) == ["2026-12-21", "2026-12-22", "2026-12-23"])
        #expect(days.map(\.name) == ["Push", "Workout", "Legs"])
        #expect(days[1].workout == nil)
    }

    @Test("the lifter's own days are named from the phone before the server has them")
    func own() {
        let days = PersonDay.all(
            bar(["2026-12-22"], planned: 3, me: true), tab: tab([]),
            own: OwnWeek(days: ["2026-12-22"], names: ["2026-12-22": "Upper"]), monday: monday)
        #expect(days.map(\.name) == ["Upper"])
    }
}
