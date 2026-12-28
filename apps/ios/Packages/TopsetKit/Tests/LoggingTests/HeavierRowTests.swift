import Testing

@testable import Logging

@MainActor
@Suite("The offer to go heavier")
struct HeavierRowTests {
    @Test("says which sets go up")
    func scope() {
        #expect(HeavierRow.scope(3) == "For the 3 sets left")
        #expect(HeavierRow.scope(1) == "For the last set")
    }
}
