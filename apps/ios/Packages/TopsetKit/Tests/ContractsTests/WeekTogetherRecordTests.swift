import Foundation
import Testing

@testable import Contracts

@Suite("The week friends share")
struct WeekTogetherRecordTests {
    private let week = WeekTogetherRecord(
        from: "2026-12-21", planned: 7,
        plates: [.init(athleteID: "me", localDate: "2026-12-21"), .init(athleteID: "r", localDate: "2026-12-22")],
        distances: [.init(athleteID: "r", metres: 5000)])

    @Test("reads with the contract's keys")
    func reads() throws {
        let json = """
            {"from":"2026-12-21","planned":7,"plates":[{"athlete_id":"r","local_date":"2026-12-22","new_best":true}],
            "distances":[{"athlete_id":"r","metres":5000}]}
            """
        let read = try WireFormat.decoder().decode(WeekTogetherRecord.self, from: Data(json.utf8))
        #expect(read.planned == 7)
        #expect(read.plates == [.init(athleteID: "r", localDate: "2026-12-22", newBest: true)])
        #expect(read.distances == [.init(athleteID: "r", metres: 5000)])
    }

    @Test("a workout the server hasn't heard of is on the bar, once, and never past the plan")
    func adding() {
        let days = ["2026-12-21", "2026-12-23", "2026-12-24"]
        let added = week.adding("me", days: days, metres: 0, plan: 2)
        #expect(added.plates.map(\.localDate) == ["2026-12-21", "2026-12-22", "2026-12-23"])
        #expect(added.planned == 7)
        #expect(added.distances == week.distances)
        #expect(added.adding("me", days: days, metres: 0, plan: 2) == added)
    }

    @Test("with no plan each workout brings its own place on the bar")
    func noPlan() {
        let added = week.adding("me", days: ["2026-12-21", "2026-12-23"], metres: 0, plan: nil)
        #expect(added.plates.count == 3)
        #expect(added.planned == 8)
    }

    @Test("a walk moves the lifter up the trail, and an older figure never moves them back")
    func walking() {
        let ahead = week.adding("me", days: [], metres: 6000, plan: 3)
        #expect(ahead.distances.map(\.athleteID) == ["me", "r"])
        #expect(ahead.adding("me", days: [], metres: 100, plan: 3) == ahead)
    }

    @Test("last week's copy is an empty bar with the same plan on Monday")
    func monday() {
        #expect(week.current(monday: "2026-12-21") == week)
        let next = week.current(monday: "2026-12-28")
        #expect(next.planned == 7)
        #expect(next.plates.isEmpty && next.distances.isEmpty)
    }

    @Test("a friend who leaves takes their plates and their plan with them")
    func without() {
        let left = week.without("r", planned: 4)
        #expect(left.planned == 3)
        #expect(left.plates.map(\.athleteID) == ["me"])
        #expect(left.distances.isEmpty)
    }
}
