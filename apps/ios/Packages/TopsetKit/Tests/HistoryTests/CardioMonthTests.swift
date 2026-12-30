import DesignSystem
import Foundation
import Testing

@testable import History
@testable import Store

@Suite("A month of one kind of cardio")
struct CardioMonthTests {
    private func month(_ runs: [RunSummary], _ kind: CardioGroup = .runs) -> CardioMonth? {
        let runs = runs.sorted { $0.startedAt > $1.startedAt }
        return CardioMonth(
            runs, kind: kind, measure: CardioMeasure(runs, kind: kind), now: CardioSamples.now)
    }

    /// Dec 1, 2026 is a Tuesday, and today is Thursday the 24th.
    @Test("a shelf a week, something on each day it was done, and how far this month")
    func thisMonth() throws {
        let month = try #require(
            month([.run("2026-12-21", miles: 4), .run("2026-12-01", miles: 3), .run("2026-11-20", miles: 5)]))
        #expect(month.number == "7" && month.unit == "mi this month")
        #expect(month.rack.shelves.map(\.trained) == [[1], [], [], [0], []])
    }

    @Test("after months away it is the last month with any, never a zero")
    func away() throws {
        let may = try #require(month([.run("2026-05-12", miles: 3), .run("2026-05-02", miles: 3)]))
        #expect(may.number == "6" && may.unit == "mi in May")
        #expect(month([.run("2025-05-12", miles: 3), .run("2025-05-02", miles: 3)])?.unit == "mi in May 2025")
        #expect(month([]) == nil)
    }

    @Test("a month that starts on a Sunday has six shelves")
    func long() {
        #expect(month([.run("2026-11-21", miles: 1), .run("2026-11-01", miles: 1)])?.rack.shelves.count == 6)
    }

    @Test("the only one says when it was")
    func first() {
        #expect(month([.run("2026-12-24", miles: 0.87)])?.unit == "mi today")
        #expect(month([.run("2026-12-17", miles: 2)])?.unit == "mi on Dec 17")
    }

    @Test("ones with nothing measured are counted")
    func counted() {
        let swims = [
            RunSummary.piece("swimming", "2026-12-21", minutes: nil),
            .piece("swimming", "2026-12-22", minutes: nil),
        ]
        let month = month(swims, .only("swimming"))
        #expect(month?.number == "2" && month?.unit == "swims this month")
    }
}
