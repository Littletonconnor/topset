import Testing

@testable import DesignSystem

@MainActor
@Suite("Waiting on you")
struct WaitingSectionTests {
    @Test("three rows show, and Show more holds the rest until it is tapped")
    func cap() {
        #expect(WaitingSection.hidden(of: 0, showsAll: false) == 0)
        #expect(WaitingSection.hidden(of: 3, showsAll: false) == 0)
        #expect(WaitingSection.hidden(of: 5, showsAll: false) == 2)
        #expect(WaitingSection.hidden(of: 5, showsAll: true) == 0)
    }
}
