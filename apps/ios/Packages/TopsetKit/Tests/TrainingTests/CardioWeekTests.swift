import Testing

@testable import Training

@Suite("Weeks of cardio")
struct CardioWeekTests {
    @Test("time adds up by kind in its own week, and an empty week keeps its place")
    func weeks() {
        let weeks = CardioWeek.last(
            3,
            of: [
                .init(localDate: "2026-12-21", seconds: 2700, family: .ride),
                .init(localDate: "2026-12-23", seconds: 1800, family: .run),
                .init(localDate: "2026-12-23", seconds: 1200, family: .ride),
                .init(localDate: "2026-12-12", seconds: 600, family: .other),
                .init(localDate: "2026-10-01", seconds: 600, family: .walk),
            ], through: "2026-12-24")
        #expect(weeks.map(\.monday) == ["2026-12-07", "2026-12-14", "2026-12-21"])
        #expect(weeks.map(\.seconds) == [600, 0, 5700])
        #expect(weeks[2].seconds(.ride) == 3900 && weeks[2].count(.ride) == 2)
        #expect(weeks[2].count(.walk) == 0)
    }
}
