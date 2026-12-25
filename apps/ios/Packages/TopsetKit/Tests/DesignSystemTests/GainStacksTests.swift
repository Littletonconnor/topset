import Testing

@testable import DesignSystem

@Suite("What a lift gained, as stacks")
struct GainStacksTests {
    @Test("a plate for each pound, none for a lift that went down")
    func pounds() {
        #expect(GainStacks.plates([2.2, 6, -1.4]) == [2, 6, 0])
    }

    @Test("a big gain shares its plates out, so the stacks keep their proportions")
    func big() {
        #expect(GainStacks.plates([16, 8]) == [8, 4])
        #expect(GainStacks.plates([]) == [])
    }
}
