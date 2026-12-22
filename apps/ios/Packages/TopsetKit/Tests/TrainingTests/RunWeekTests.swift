import Testing

@testable import Training

@Suite("Run week")
struct RunWeekTests {
    private func outing(_ day: String, _ metres: Double, seconds: Double? = 600, walk: Bool = false) -> RunWeek.Outing {
        RunWeek.Outing(localDate: day, metres: metres, seconds: seconds, isWalk: walk)
    }

    @Test("adds up runs and walks apart, Monday to Sunday, oldest week first")
    func weeks() {
        // 2026-12-22 is a Tuesday; the week before runs Monday 14 to Sunday 20.
        let weeks = RunWeek.last(
            3,
            of: [
                outing("2026-12-22", 5000), outing("2026-12-21", 1000, walk: true), outing("2026-12-20", 3000),
                outing("2026-12-14", 4000, seconds: nil),
            ], through: "2026-12-22")
        #expect(weeks.map(\.monday) == ["2026-12-07", "2026-12-14", "2026-12-21"])
        #expect(weeks.map(\.runMetres) == [0, 7000, 5000])
        #expect(weeks.map(\.walkMetres) == [0, 0, 1000])
        #expect(weeks.map(\.runs) == [0, 2, 1])
        #expect(weeks.map(\.walks) == [0, 0, 1])
        #expect(weeks.map(\.seconds) == [0, 600, 1200])
        #expect(weeks.last?.metres == 6000)
    }

    @Test("leaves out what is older than the first week or dated after this one")
    func outside() {
        let weeks = RunWeek.last(
            2, of: [outing("2026-12-13", 1000), outing("2026-12-28", 1000)], through: "2026-12-22")
        #expect(weeks.map(\.metres) == [0, 0])
    }

    @Test("weeks count across a new year")
    func newYear() {
        let weeks = RunWeek.last(2, of: [outing("2026-12-31", 1000)], through: "2027-01-05")
        #expect(weeks.map(\.monday) == ["2026-12-28", "2027-01-04"])
        #expect(weeks.map(\.metres) == [1000, 0])
    }
}
