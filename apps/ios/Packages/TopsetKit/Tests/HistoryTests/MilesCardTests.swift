import Foundation
import Store
import Testing
import Training

@testable import History

@Suite("Miles card")
struct MilesCardTests {
    private func weeks(_ metres: [Double]) -> [RunWeek] {
        let calendar = Calendar.iso
        let last = LocalDate.date(from: "2026-12-21") ?? .now
        let outings = metres.reversed().enumerated().compactMap { back, metres -> RunWeek.Outing? in
            guard metres > 0, let day = calendar.date(byAdding: .day, value: -7 * back, to: last) else { return nil }
            return RunWeek.Outing(localDate: LocalDate.string(for: day), metres: metres, seconds: nil, isWalk: false)
        }
        return RunWeek.last(metres.count, of: outings, through: "2026-12-21")
    }

    @Test("the furthest week is only this one, and only once there is another to beat")
    func furthest() {
        #expect(MilesCard.isFurthest(weeks([1000, 0, 2000])))
        #expect(!MilesCard.isFurthest(weeks([3000, 0, 2000])))
        #expect(!MilesCard.isFurthest(weeks([2000, 2000])))
        #expect(!MilesCard.isFurthest(weeks([0, 0, 2000])))
    }

    @Test("a month is named under its first week")
    func months() {
        // Mondays from Oct 5 to Dec 21.
        let months = MilesCard.months(weeks(Array(repeating: 1000, count: 12)).map(\.monday))
        #expect(months.count == 2)
    }
}
