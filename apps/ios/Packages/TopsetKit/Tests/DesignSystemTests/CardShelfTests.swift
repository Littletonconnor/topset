import CoreGraphics
import Testing

@testable import DesignSystem

@Suite("Cards to swipe")
struct CardShelfTests {
    @Test("the only card fills the page, and with more the next one shows at the edge")
    func width() {
        #expect(ShelfWidth.card(of: 1, page: 370, most: 312) == 370)
        #expect(ShelfWidth.card(of: 2, page: 370, most: 312) == 312)
        #expect(ShelfWidth.card(of: 5, page: 288, most: 312) == 288)
    }
}
