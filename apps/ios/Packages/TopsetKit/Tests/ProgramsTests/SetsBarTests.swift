import Testing

@testable import Programs

@MainActor
@Suite("A muscle's sets as a loaded bar")
struct SetsBarTests {
    @Test("a place for each set the week will have, filled for the ones it has")
    func plates() {
        #expect(SetsBar.plates(now: 6, aim: 10) == 10)
        #expect(SetsBar.plates(now: 12.5, aim: 12) == 13)
        #expect((0..<10).map { SetsBar.filled($0, now: 6) }.reduce(0, +) == 6)
        #expect(SetsBar.filled(6, now: 6.5) == 0.5)
        #expect(SetsBar.filled(9, now: 6) == 0)
    }
}
