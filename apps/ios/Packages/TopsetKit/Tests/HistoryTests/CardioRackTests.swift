import DesignSystem
import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("The rack on Cardio")
struct CardioRackTests {
    /// Thursday, Dec 24, 2026.
    private let now = CardioSamples.now

    private func rack(_ runs: [RunSummary], _ kind: CardioGroup? = nil, bests: Set<String> = []) -> CardioRack? {
        let runs = runs.sorted { $0.startedAt > $1.startedAt }
        return CardioRack(runs, kind: kind, measure: CardioMeasure(runs, kind: kind), bests: bests, now: now)
    }

    @Test("a shelf for each kind in 4 weeks, the most time first, the oldest at the left")
    func kinds() throws {
        let best = RunSummary.piece("stationary-bike", "2026-12-20", minutes: 400, miles: 90)
        let rack = try #require(
            rack(
                [
                    .run("2026-12-21", miles: 4, minutes: 300), .run("2026-12-01", miles: 4, minutes: 10),
                    .piece("spin-bike", "2026-12-22", minutes: 40), best, .walk("2026-11-20", miles: 2),
                ], bests: [best.id]))
        #expect(rack.number == "12" && rack.unit == "hours in 4 weeks")
        #expect(rack.shelves.map(\.name) == ["Rides", "Runs"] && rack.shelves.map(\.item) == [.wheel, .shoe])
        #expect(rack.shelves.map(\.workouts) == [[true, false], [false, false]])
        #expect(rack.shelves.map(\.detail) == ["7 h 20 min", "5 h 10 min"])
        #expect(rack.caption == "One for each workout. Gold had a new best.")
    }

    @Test("a kind has a shelf a month from its first, one with none in it kept")
    func months() throws {
        let runs: [RunSummary] = [
            .run("2026-12-21", miles: 4), .run("2026-10-02", miles: 3), .run("2026-10-20", miles: 5),
        ]
        let rack = try #require(rack(runs, .runs))
        #expect(rack.number == "12" && rack.unit == "mi in 3 months")
        #expect(rack.shelves.map(\.name) == ["October", "November", "December"])
        #expect(rack.shelves.map(\.workouts.count) == [2, 0, 1] && rack.shelves[1].detail == nil)
        #expect(rack.caption == "A shoe for each run.")
        #expect(self.rack([.walk("2026-11-21", miles: 1), .walk("2026-12-21", miles: 1)], .walks)?.shelves.count == 2)
    }

    @Test("the only one says when it was")
    func first() {
        #expect(rack([.run("2026-12-24", miles: 0.87)], .runs)?.unit == "mi today")
        #expect(rack([.run("2026-12-17", miles: 2)], .runs)?.unit == "mi on Dec 17")
    }

    @Test("after months away it goes back to the last ones, never a zero")
    func away() {
        let runs: [RunSummary] = [.run("2026-05-12", miles: 3), .run("2026-05-02", miles: 3)]
        #expect(rack(runs)?.number == "60" && rack(runs)?.unit == "min up to May 12")
        #expect(rack(runs, .runs)?.number == "6" && rack(runs, .runs)?.unit == "mi up to May 12")
        #expect(rack([]) == nil)
    }

    @Test("a swim has goggles, and a class with nothing measured is counted")
    func items() throws {
        let rack = try #require(
            rack([.piece("swimming", "2026-12-21", minutes: nil), .piece("hiit-class", "2026-12-22", minutes: nil)]))
        #expect(Set(rack.shelves.map(\.item)) == [.goggles, .stopwatch])
        #expect(rack.number == "2" && rack.unit == "workouts in 4 weeks")
    }
}
