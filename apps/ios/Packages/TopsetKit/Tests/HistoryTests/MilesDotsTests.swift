import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("Miles as dots")
struct MilesDotsTests {
    private let mile = RunUnit.mi.metres

    private func outing(_ day: String, miles: Double, walk: Bool = true) -> RunSummary {
        RunSummary(
            workoutID: day + "\(miles)", exerciseID: walk ? RunExercises.walk : RunExercises.outdoor, name: "",
            localDate: day, startedAt: LocalDate.date(from: day) ?? .distantPast, metres: miles * mile, seconds: 600,
            detail: nil, source: nil)
    }

    private func dots(_ outings: [RunSummary], today: String = "2026-12-24") -> MilesDots {
        MilesDots(RunDay.days(outings, unit: .mi), unit: .mi, first: "2026-10-05", today: today)
    }

    @Test("a lifter who started on Sunday sees the days since, not weeks of nothing")
    func startsAtTheFirst() {
        let miles = dots([
            outing("2026-12-20", miles: 0.7), outing("2026-12-21", miles: 1.12), outing("2026-12-23", miles: 1.42),
            outing("2026-12-23", miles: 1), outing("2026-12-24", miles: 0.76),
        ])
        #expect(miles.days.map(\.id) == ["2026-12-20", "2026-12-21", "2026-12-23", "2026-12-24"])
        #expect(miles.dayCount == 5)
        #expect(miles.ticks().count == 5)
        #expect(miles.isFew && !miles.hasBoth)
        #expect(miles.axis.lines == [0, 1, 2, 3])
    }

    @Test("two walks in two days still have a few days around them")
    func fewestDays() {
        #expect(dots([outing("2026-12-23", miles: 1), outing("2026-12-24", miles: 2)]).dayCount == 5)
        #expect(dots([]).dayCount == 5)
    }

    @Test("a run and a walk on one day are two dots; days before the chart are left out")
    func both() {
        let miles = dots([
            outing("2026-08-01", miles: 9), outing("2026-10-05", miles: 3, walk: false),
            outing("2026-10-05", miles: 1),
        ])
        #expect(miles.dots.map(\.isWalk) == [false, true])
        #expect(miles.hasBoth && !miles.isFew)
        #expect(miles.ticks().count <= 4)
    }

    @Test("a touch reads the closest day out")
    func nearest() throws {
        let miles = dots([outing("2026-12-20", miles: 1), outing("2026-12-24", miles: 2)])
        let monday = try #require(LocalDate.date(from: "2026-12-21"))
        #expect(miles.nearest(monday)?.id == "2026-12-20")
        #expect(miles.nearest(.distantFuture)?.id == "2026-12-24")
        #expect(dots([]).nearest(monday) == nil)
    }

    @Test("the lines beside the chart are round and fit the longest day", arguments: [0, 0.25, 2.42, 6, 26.2, 400])
    func axis(longest: Double) {
        let axis = MilesAxis(longest: longest)
        #expect(axis.top >= longest && axis.top > 0)
        #expect((2...5).contains(axis.lines.count))
    }
}
