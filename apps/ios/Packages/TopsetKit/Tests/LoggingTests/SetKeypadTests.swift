import CoreGraphics
import Testing

@testable import Logging

@Suite("Set keypad")
struct SetKeypadTests {
    @Test("a swipe that runs down at least 40 pt puts the keypad away")
    func swipeDownCloses() {
        #expect(SetKeypad.closes(CGSize(width: 0, height: 60)))
        #expect(SetKeypad.closes(CGSize(width: 20, height: 41)))
    }

    @Test("a short, upward or mostly sideways swipe leaves it open")
    func otherSwipesStay() {
        #expect(!SetKeypad.closes(CGSize(width: 0, height: 30)))
        #expect(!SetKeypad.closes(CGSize(width: 0, height: -80)))
        #expect(!SetKeypad.closes(CGSize(width: 90, height: 50)))
    }
}
