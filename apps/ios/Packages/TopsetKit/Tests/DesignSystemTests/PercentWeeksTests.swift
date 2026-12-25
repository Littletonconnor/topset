import Testing

@testable import DesignSystem

@Suite("A lift's weeks at a percent")
struct PercentWeeksTests {
    @Test("the heaviest week has the tallest stack, the easy one the shortest, and every step shows")
    func steps() {
        #expect(PercentWeeks.plates([235, 250, 265, 200]) == [4, 5, 6, 2])
    }

    @Test("the same weight every week is the same stack")
    func level() {
        #expect(PercentWeeks.plates([200, 200]) == [6, 6])
        #expect(PercentWeeks.plates([]).isEmpty)
    }
}
