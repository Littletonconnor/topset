import DesignSystem
import Foundation
import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("One person's bar")
struct PersonBarTests {
    private func bar(_ days: [String], planned: Int?, me: Bool = false) -> PersonBar {
        let person = FriendRecord(
            athleteID: "r", displayName: "Riley Chen", me: me, friendsSince: nil,
            week: FriendWeekRecord(trained: days.count, planned: planned))
        return PersonBar(person, plates: days.map { .init(athleteID: "r", localDate: $0) }, color: .red)
    }

    @Test("counts against their own plan")
    func counts() {
        let short = bar(["2026-12-21"], planned: 3)
        #expect(short.count == "1 of 3")
        #expect(!short.isFull)
        let full = bar(["2026-12-21", "2026-12-22"], planned: 2)
        #expect(full.isFull)
    }

    @Test("with no plan it counts workouts and is never full")
    func unplanned() {
        let bar = bar(["2026-12-21"], planned: nil)
        #expect(bar.count == "1 workout")
        #expect(!bar.isFull)
        #expect(bar.room > bar.done)
    }
}
