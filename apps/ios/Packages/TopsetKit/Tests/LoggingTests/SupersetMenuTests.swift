import Testing

@testable import Logging

@MainActor
@Suite("Superset menu")
struct SupersetMenuTests {
    @Test("Remove says both lifts for a pair and counts a giant set's")
    func removeTitle() {
        #expect(SupersetMenu.removeTitle(2) == "Remove both lifts")
        #expect(SupersetMenu.removeTitle(3) == "Remove all 3 lifts")
    }
}
