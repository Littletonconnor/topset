import Store
import Testing

@testable import Home

@Suite("Get set up on Today")
struct StarterSectionTests {
    @Test("a practice closed half way asks to be picked up again")
    func partWay() {
        #expect(StarterSection.detail(.practice, isPartWay: true) != StarterSection.detail(.practice))
        #expect(StarterSection.practiceButton(isPartWay: true) == "Continue")
        #expect(StarterSection.practiceButton(isPartWay: false) == "Start")
        #expect(StarterSection.detail(.gym, isPartWay: true) == StarterSection.detail(.gym))
    }
}
