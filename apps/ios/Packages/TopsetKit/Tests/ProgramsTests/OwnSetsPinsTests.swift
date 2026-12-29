import Testing

@testable import Programs

@Suite("What each number of sets gained, as stacks")
struct OwnSetsPinsTests {
    @Test("a plate for each pound, none for a lift that went down")
    func pounds() {
        #expect(OwnSetsPins.plates([2.2, 6, -1.4]) == [2, 6, 0])
    }

    @Test("a big gain shares its plates out, so the stacks keep their proportions")
    func big() {
        #expect(OwnSetsPins.plates([16, 8]) == [8, 4])
        #expect(OwnSetsPins.plates([]) == [])
    }
}
