import CoreGraphics
import Testing

@testable import Logging

@Suite("Check place")
@MainActor
struct CheckPlaceTests {
    @Test("the next set's card goes where the last one was, set after set")
    func holds() {
        let place = CheckPlace()
        place.page = .init(top: 100, height: 500)
        #expect(place.moved("a", to: .init(top: 300, height: 100)) == nil)
        // A logged set's line pushed the next card down by 48.
        #expect(place.moved("b", to: .init(top: 348, height: 100)) == .init(anchor: 0.5, shift: 48))
        // Still sliding back when the next is logged: it goes to the first place, not half way.
        #expect(place.moved("b", to: .init(top: 320, height: 100)) == nil)
        #expect(place.moved("c", to: .init(top: 368, height: 100)) == .init(anchor: 0.5, shift: 68))
    }

    @Test("a card that scrolled away is held where the lifter left it")
    func afterAScroll() {
        let place = CheckPlace()
        place.page = .init(top: 0, height: 500)
        _ = place.moved("a", to: .init(top: 300, height: 100))
        place.letGo()
        #expect(place.moved("a", to: .init(top: 200, height: 100)) == nil)
        #expect(place.moved("b", to: .init(top: 248, height: 100))?.anchor == 0.5)
    }

    @Test("after typing, the next check goes back to where it was before the keypad came up")
    func afterTyping() {
        let place = CheckPlace()
        place.page = .init(top: 0, height: 500)
        _ = place.moved("a", to: .init(top: 200, height: 100))
        place.typing()
        place.typing()
        #expect(place.moved("b", to: .init(top: 348, height: 100)) == .init(anchor: 0.5, shift: 148))
    }

    @Test("the message about a changed set never covers that set")
    func clearOfAMessage() {
        let place = CheckPlace()
        place.page = .init(top: 100, height: 500)
        _ = place.moved("a", to: .init(top: 420, height: 100))
        #expect(place.uncover() == nil)
        place.covered = 100
        #expect(place.uncover() == .init(anchor: 0.75, shift: 20))
        // Back from the keypad, the card goes above the message, not to where the message is.
        place.typing()
        #expect(place.moved("b", to: .init(top: 468, height: 100)) == .init(anchor: 0.75, shift: 68))
        #expect(place.moved("b", to: .init(top: 400, height: 100)) == nil)
        #expect(place.uncover() == nil)
        // Once it has gone, the next check is back under the thumb.
        place.covered = 0
        #expect(place.moved("c", to: .init(top: 448, height: 100)) == .init(anchor: 0.8, shift: 28))
    }

    @Test("a check is never held under the rest timer, and a card taller than the page stays put")
    func inSight() {
        #expect(CheckPlace.anchor(bottom: 700, height: 100, in: .init(top: 100, height: 500)) == 1)
        #expect(CheckPlace.anchor(bottom: 120, height: 100, in: .init(top: 100, height: 500)) == 0)
        #expect(CheckPlace.anchor(bottom: 400, height: 600, in: .init(top: 100, height: 500)) == nil)
    }
}
