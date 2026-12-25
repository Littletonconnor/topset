import Testing

@testable import DesignSystem

@Suite("Day 1 beside now, as stacks")
struct ThenNowStacksTests {
    private func plates(_ then: Double, _ now: Double) -> [Int] {
        let counts = ThenNowStacks.plates(then, now)
        return [counts.then, counts.now]
    }

    @Test("each plate stands for the same weight, ten at most")
    func scale() {
        #expect(plates(60, 80) == [6, 8])
        #expect(plates(140, 170) == [7, 9])
        #expect(plates(8, 10) == [8, 10])
        #expect(plates(60, 40) == [6, 4])
    }

    @Test("a small gain still gets a plate, and nothing stands on an empty pin")
    func small() {
        #expect(plates(200, 202.5) == [8, 9])
        #expect(plates(5, 100) == [1, 10])
    }
}
