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
        #expect(held(by: rows[1], among: rows.reversed()).map(\.title) == ["Fastest session"])
    }
}
