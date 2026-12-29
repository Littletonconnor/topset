import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("The records a run or a ride still holds")
struct CardioRecordTests {
    private func held(by run: RunSummary, among all: [RunSummary]) -> [CardioRecord] {
        CardioRecord.held(by: run, among: all, unit: .mi)
    }

    @Test("a run names the ones it still holds, against runs alone, and the only one names none")
    func runs() {
        let long = RunSummary.run("2026-12-02", miles: 6)
        let short = RunSummary.run("2026-12-21", miles: 3)
        let walk = RunSummary.walk("2026-12-15", miles: 9)
        #expect(
            held(by: long, among: [short, walk, long]).map(\.title) == ["Fastest mile", "Fastest 5K", "Longest run"])
        #expect(held(by: short, among: [short, walk, long]).isEmpty)
        #expect(held(by: long, among: [walk, long]).isEmpty)
    }

    @Test("only the fastest ride is the fastest: not the only one, and a tie stays with the earlier")
    func rides() {
        func ride(_ day: String, miles: Double) -> RunSummary {
            .piece("stationary-bike", day, minutes: 40, miles: miles)
        }
        let (slow, fast, tie) = (
            ride("2026-12-01", miles: 8), ride("2026-12-08", miles: 9), ride("2026-12-15", miles: 9)
        )
        #expect(held(by: fast, among: [fast]).isEmpty)
        #expect(held(by: fast, among: [tie, fast, slow]).map(\.value) == ["13.5 mph"])
        #expect(held(by: tie, among: [tie, fast, slow]).isEmpty)
        #expect(held(by: slow, among: [tie, fast, slow]).isEmpty)
    }

    @Test("on a rower less time is faster")
    func rower() {
        let rows = [9.0, 8].enumerated().map {
            RunSummary.piece("rowing-machine", "2026-12-0\($0.offset + 1)", minutes: $0.element, miles: 1.25)
        }
        #expect(held(by: rows[1], among: rows.reversed()).map(\.title) == ["Fastest workout"])
    }
}

@Suite("Which workouts set a new best")
struct CardioNewBestTests {
    private func bests(_ runs: [RunSummary]) -> Set<String> {
        let ids = CardioRecord.newBests(runs.sorted { $0.startedAt > $1.startedAt }, unit: .mi)
        return Set(runs.filter { ids.contains($0.id) }.map(\.localDate))
    }

    @Test("one beaten since still set it, the first and a tie never did")
    func since() {
        #expect(
            bests([
                .run("2026-12-01", miles: 3), .run("2026-12-05", miles: 4, minutes: 60),
                .run("2026-12-08", miles: 4, minutes: 60), .run("2026-12-12", miles: 5, minutes: 90),
            ]) == ["2026-12-05", "2026-12-12"])
    }

    @Test("a ride goes by its speed, against the same machine")
    func rides() {
        #expect(
            bests([
                .piece("stationary-bike", "2026-12-01", minutes: 60, miles: 12),
                .piece("outdoor-cycling", "2026-12-02", minutes: 60, miles: 15),
                .piece("stationary-bike", "2026-12-03", minutes: 60, miles: 13),
                .piece("stationary-bike", "2026-12-04", minutes: 60, miles: 11),
            ]) == ["2026-12-03"])
    }
}
