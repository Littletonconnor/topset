import Foundation
import Store
import Testing

@testable import Home

@MainActor
@Suite("Week strip")
struct WeekStripTests {
    /// Wednesday, Dec 16 2026, at noon; the week runs Monday 14 to Sunday 20.
    private let wednesday = Calendar.iso.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 12)) ?? .now

    private func plan(planned: Set<Int>, lifted: Set<String>) -> WeekPlan {
        var data = HomeData()
        data.now = wednesday
        data.plannedWeekdays = planned
        data.liftedOn = lifted
        return WeekPlan(data: data)
    }

    @Test("counts days lifted against the days the program plans")
    func onTrack() {
        let week = plan(planned: [1, 3, 5, 6], lifted: ["2026-12-14"])
        #expect(week.lifted == 1)
        #expect(week.planned.count == 4)
        #expect(week.spoken == "1 of 4 days lifted this week. On track")
        #expect(week.verdict == .up("On track"))
        #expect(week.days.filter(\.planned).map(\.number) == [14, 16, 18, 19])
        #expect(week.days.filter(\.lifted).map(\.number) == [14])
    }

    @Test("a run fills its circle and none of the program's days")
    func runs() {
        var data = HomeData()
        data.now = wednesday
        data.plannedWeekdays = [1, 3, 5, 6]
        data.liftedOn = ["2026-12-14", "2026-12-15"]
        data.cardioOnly = ["2026-12-15"]
        let week = WeekPlan(data: data)
        #expect(week.days.filter(\.lifted).map(\.number) == [14, 15])
        #expect(week.spoken == "1 of 4 days lifted this week. On track")
    }

    @Test("a planned day missed turns the verdict to what is left, never red")
    func missed() {
        let week = plan(planned: [1, 3, 5, 6], lifted: [])
        #expect(week.verdict == .neutral("4 to go"))
        #expect(week.spoken.contains("1 planned day missed"))
    }

    @Test("the week's first planned day, today, says so")
    func firstToday() {
        #expect(plan(planned: [3, 5], lifted: []).verdict == .neutral("First one today"))
    }

    @Test("more left than days left needs attention")
    func attention() {
        #expect(plan(planned: [1, 2, 3, 4, 5, 6, 7], lifted: []).verdict == .attention("7 to go · 5 days left"))
    }

    @Test("every planned day lifted is a done week, extra days count too")
    func done() {
        let week = plan(planned: [1, 3], lifted: ["2026-12-14", "2026-12-15", "2026-12-16"])
        #expect(week.lifted == 3)
        #expect(week.verdict == .up("Week done"))
    }

    @Test("with no program it counts days alone")
    func noProgram() {
        let week = plan(planned: [], lifted: ["2026-12-14", "2026-12-15"])
        #expect(week.verdict == .neutral("Lifted this week"))
        #expect(plan(planned: [], lifted: ["2026-12-14"]).spoken.hasPrefix("1 day lifted this week"))
        #expect(plan(planned: [], lifted: []).verdict == .neutral("Lift any day"))
    }
}
