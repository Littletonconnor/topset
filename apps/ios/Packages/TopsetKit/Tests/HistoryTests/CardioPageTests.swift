import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("Cardio in time")
struct CardioPageTests {
    private func piece(_ id: String, _ day: String, minutes: Double, miles: Double = 0)
        -> RunSummary
    {
        RunSummary(
            workoutID: day + id, exerciseID: id, name: "", localDate: day,
            startedAt: LocalDate.date(from: day) ?? .distantPast, metres: miles * RunUnit.mi.metres,
            seconds: minutes * 60, detail: nil, source: nil)
    }

    @Test("a lifter who only runs and walks has no page in time: theirs is in miles")
    func onFoot() {
        #expect(CardioPage([piece("walk", "2026-12-21", minutes: 30, miles: 1)], unit: .mi, today: "2026-12-22") == nil)
        #expect(CardioPage([], unit: .mi, today: "2026-12-22") == nil)
    }

    @Test("weeks add up in time, with every family in the order it stacks")
    func weeks() throws {
        let all = [
            piece("spin-bike", "2026-12-21", minutes: 45), piece("outdoor-run", "2026-12-21", minutes: 27, miles: 3),
            piece("walk", "2026-12-22", minutes: 38, miles: 2.1), piece("rowing-machine", "2026-12-02", minutes: 20),
        ]
        let page = try #require(CardioPage(all, unit: .mi, today: "2026-12-22"))
        #expect(page.weeks.map(\.id) == ["2026-12-21", "2026-11-30"])
        #expect(page.weeks.map(\.seconds) == [110 * 60, 20 * 60])
        #expect(page.longest == 72 * 60)
        #expect(page.families == [.ride, .run, .walk, .other])
        #expect(page.week(tapped: "2026-12-14") == "2026-11-30")
    }

    @Test("a row says what the time was")
    func words() {
        let words = RunningWords(unit: .mi)
        func text(_ outings: [RunSummary]) -> String {
            words.pieces(RunDay(id: "2026-12-21", outings: outings, unit: .mi))
        }
        var spin = piece("spin-bike", "2026-12-21", minutes: 45)
        spin.source = "Apple Watch"
        #expect(text([spin]) == "Spin class, from Apple Watch")
        #expect(text([piece("walk", "2026-12-21", minutes: 38, miles: 2.1)]) == "Outdoor walk, 2.1 mi")
        var run = piece("outdoor-run", "2026-12-21", minutes: 27, miles: 3)
        run.startedAt = run.startedAt.addingTimeInterval(3600)
        #expect(text([run, spin]) == "Spin class and 3 mi run")
    }

    @Test("the hours beside the chart are round, and the longest week fits under the top one")
    func axis() {
        #expect(CardioTimeAxis(longest: 9300) == CardioTimeAxis(longest: 10_000))
        let axis = CardioTimeAxis(longest: 9300)
        #expect(axis.lines == [3600, 7200, 10_800])
        #expect(CardioTimeAxis(longest: 45 * 60).lines == [1200, 2400, 3600])
        #expect(CardioTimeAxis(longest: 0).lines == [600])
        let huge = CardioTimeAxis(longest: 50 * 3600)
        #expect(huge.top >= 50 * 3600 && huge.lines.count <= 4)
    }
}
