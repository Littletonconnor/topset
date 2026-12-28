import CoreGraphics
import Testing

@testable import DesignSystem

@Suite("A card on Waiting on you")
struct WaitingCardTests {
    private let card = CGSize(width: 312, height: 188)
    private let page = CGRect(x: -16, y: -400, width: 402, height: 800)

    @Test("a card counts as seen once all of it is inside the shelf and the page")
    func seen() {
        #expect(WaitingCard.isWhole(card, across: CGRect(x: 0, y: 0, width: 370, height: 188), down: page))
    }

    @Test("the next card at the edge of the shelf has not been seen")
    func atTheEdge() {
        #expect(!WaitingCard.isWhole(card, across: CGRect(x: -324, y: 0, width: 370, height: 188), down: page))
    }

    @Test("a card still under the edge of the screen has not been seen, whole as it is on its shelf")
    func underTheEdge() {
        let below = CGRect(x: -16, y: -780, width: 402, height: 800)
        #expect(!WaitingCard.isWhole(card, across: CGRect(x: 0, y: 0, width: 370, height: 188), down: below))
    }

    @Test("a card with no place yet has not been seen")
    func unplaced() {
        #expect(!WaitingCard.isWhole(card, across: nil, down: page))
        #expect(!WaitingCard.isWhole(.zero, across: page, down: page))
    }
}
