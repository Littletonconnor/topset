import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("The rack over every workout of a lift")
struct LiftRackTests {
    /// Monday, Dec 28, 2026.
    private let now = Calendar.iso.date(from: DateComponents(year: 2026, month: 12, day: 28, hour: 12)) ?? .now

    /// A workout this many days ago, newest first.
    private func rows(_ ago: [Int], best: Set<Int> = []) -> [SessionRows.Row] {
        ago.map { days in
            SessionRows.Row(
                id: "\(days)", date: now.addingTimeInterval(-Double(days) * 86_400), line: nil, change: nil,
                weeksOff: nil, isBest: best.contains(days), value: days == 0 ? 200 : 185)
        }
    }

    private func rack(_ rows: [SessionRows.Row], _ period: ExerciseScreen.Period) -> LiftRack {
        LiftRack(rows, over: period, measure: .weight, now: now)
    }

    @Test("a plate for each workout, oldest first, with the best weight on the shelf")
    func month() {
        let rack = rack(rows([0, 7, 14, 90], best: [7]), .month)
        #expect(rack.count == 3)
        #expect(rack.shelves.map(\.name) == ["December"])
        #expect(rack.shelves.first?.plates.map(\.isBest) == [false, true, false])
        #expect(rack.shelves.first?.plates.last?.size == 1)
        #expect(rack.shelves.first?.detail == "200 lb")
        #expect(rack.caption == "A plate for each workout. Gold had a new best.")
        #expect(self.rack(rows([0, 40]), .month).shelves.first?.name == "December")
        #expect(self.rack(rows([0, 29]), .month).shelves.first?.name == "Nov and Dec")
    }

    @Test("months share a shelf over a longer range, from the first workout on")
    func shelves() {
        let half = rack(rows([0, 40, 100, 150]), .sixMonths)
        #expect(half.shelves.map(\.name) == ["Jul and Aug", "Sep and Oct", "Nov and Dec"])
        #expect(half.shelves.map(\.workouts) == [1, 1, 2])
        #expect(rack(rows([0, 30]), .sixMonths).shelves.count == 1)
        let year = rack(rows([0, 100, 200, 300]), .year)
        #expect(year.shelves.map(\.name) == ["Jan to Mar", "Apr to Jun", "Jul to Sep", "Oct to Dec"])
        #expect(rack(rows([0, 100]), .all).shelves.map(\.name) == ["Jul to Sep", "Oct to Dec"])
    }

    @Test("years get a shelf each, and a full shelf holds a plate a week, then a month")
    func years() {
        let years = rack(rows(Array(stride(from: 0, to: 1_000, by: 7))), .all)
        #expect(years.shelves.map(\.name) == ["2024", "2025", "2026"])
        #expect(years.shelves.allSatisfy { $0.plates.count <= LiftRack.mostPlates })
        #expect(years.shelves.map(\.workouts).reduce(0, +) == years.count)
        #expect(years.caption == "A plate for each month.")
        let often = rack(rows(Array(stride(from: 0, to: 360, by: 3))), .year)
        #expect(often.caption == "A plate for each week.")
        #expect(often.shelves.allSatisfy { $0.plates.count <= LiftRack.mostPlates })
    }

    @Test("a range with no workouts asks for a longer one")
    func empty() {
        let rack = rack(rows([90]), .month)
        #expect(rack.shelves.isEmpty)
        #expect(rack.caption == LiftDots.emptyNote)
    }
}
