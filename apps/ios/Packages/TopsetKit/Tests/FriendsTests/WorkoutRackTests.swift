import DesignSystem
import Foundation
import Testing

@testable import Friends

@MainActor
@Suite("A rack of workouts")
struct WorkoutRackTests {
    private let now = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: 9)) ?? .now

    @Test("a friend's months are a shelf each, this one last, with a kettlebell a day and gold for a new best")
    func months() {
        let rack = WorkoutRack(
            days: ["2026-12-22", "2026-10-02", "2026-12-20", "2026-12-20", "2026-09-29"], bests: ["2026-12-22"],
            color: .green, now: now)
        #expect(rack.shelves.map(\.id) == ["2026-10", "2026-11", "2026-12"])
        #expect(
            rack.shelves.last
                == KettlebellShelf(id: "2026-12", name: "December", bells: [false, true], color: .green))
        #expect(rack.total == 3, "a day before those months isn't counted")
    }
}
