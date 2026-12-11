import Foundation
import Testing
import Training

@testable import Store

@Suite("Week report")
struct WeekReportTests {
    static let calendar = Calendar.iso
    /// Wednesday 2 Dec 2026 and Monday 14 Dec 2026, noon, in the phone's zone.
    static func day(_ day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 12)) ?? .distantPast
    }

    static let figures = WorkoutFigures(durationSeconds: 3600, tonnageLb: 10_000, workingSets: 15)

    @Test("every finished week since the first workout, newest first, gaps included")
    func weeks() {
        let workouts = [
            (startedAt: Self.day(2), figures: Self.figures), (startedAt: Self.day(3), figures: Self.figures),
        ]
        let weeks = WeekReport.weeks(workouts: workouts, checkIns: [], now: Self.day(16))
        #expect(weeks.map(\.id) == ["2026-12-07", "2026-11-30"])
        #expect(weeks.map(\.workouts) == [0, 2])
        #expect(weeks.last?.workingSets == 30)
        #expect(weeks.last?.tonnageLb == 20_000)
    }

    @Test("the week still running is left out, and a check-in joins its week")
    func checkIn() {
        let workouts = [
            (startedAt: Self.day(8), figures: Self.figures), (startedAt: Self.day(15), figures: Self.figures),
        ]
        let checkIns = [(id: "not_1", from: "2026-12-07", headline: "Every lift moved up")]
        let weeks = WeekReport.weeks(workouts: workouts, checkIns: checkIns, now: Self.day(16))
        #expect(weeks.map(\.id) == ["2026-12-07"])
        #expect(weeks.first?.checkInHeadline == "Every lift moved up")
    }
}
