import Testing

@testable import DesignSystem

@Suite("A count for each week, as stacks")
struct CountStacksTests {
    @Test("a plate for each one counted, and none for an empty week")
    func each() {
        #expect(CountStacks.plates([12, 9, 2, 0]) == [12, 9, 2, 0])
    }

    @Test("big counts share plates, and a small one still shows")
    func shared() {
        #expect(CountStacks.plates([50, 25, 1]) == [10, 5, 1])
        #expect(CountStacks.plates([]) == [])
    }
}
