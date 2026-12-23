import Testing

@testable import DesignSystem

@MainActor
@Suite("The guide over the app's screens")
struct PracticeTests {
    private let practice = Practice()

    @Test("what was opened counts as tried until the page turns")
    func visits() {
        practice.set(.keypad, open: true)
        practice.set(.keypad, open: false)
        #expect(!practice.isOpen(.keypad))
        #expect(practice.visited == [.keypad])
        practice.forgetVisits()
        #expect(practice.visited.isEmpty)
    }

    @Test("a page turns at once with no sheet up")
    func noSheet() {
        var turned = false
        practice.withoutSheet { turned = true }
        #expect(turned)
    }

    @Test("with a sheet up, the page turns once it has closed")
    func sheet() {
        var closing = false
        var turned = false
        practice.sheetOpened { closing = true }
        practice.withoutSheet { turned = true }
        #expect(closing)
        #expect(!turned)
        practice.sheetClosed()
        #expect(turned)
    }

    @Test("a sheet the lifter closed turns no page")
    func closedByHand() {
        practice.sheetOpened {}
        practice.sheetClosed()
        var turned = 0
        practice.withoutSheet { turned += 1 }
        #expect(turned == 1)
    }
}
