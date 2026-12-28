import CoreGraphics
import Testing

@testable import DesignSystem

@Suite("Waiting on you")
struct WaitingSectionTests {
    @Test("the only card fills the page, and with more the next one shows at the edge")
    func width() {
        #expect(WaitingSection.width(of: 1, page: 370) == 370)
        #expect(WaitingSection.width(of: 2, page: 370) == 312)
        #expect(WaitingSection.width(of: 5, page: 288) == 288)
    }
}
