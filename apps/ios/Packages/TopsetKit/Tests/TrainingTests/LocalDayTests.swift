import Testing

@testable import Training

@Suite("Local days")
struct LocalDayTests {
    @Test("weeks start on Monday")
    func weekStart() {
        #expect(LocalDay.weekStart("2026-12-02") == "2026-11-30")
        #expect(LocalDay.weekStart("2026-11-30") == "2026-11-30")
        #expect(LocalDay.weekStart("2027-01-03") == "2026-12-28")
    }

    @Test("adding days crosses months, years and leap days")
    func adding() {
        #expect(LocalDay.adding(1, to: "2026-12-31") == "2027-01-01")
        #expect(LocalDay.adding(-1, to: "2028-03-01") == "2028-02-29")
        #expect(LocalDay.daysBetween("2026-11-16", "2026-12-02") == 16)
    }
}
