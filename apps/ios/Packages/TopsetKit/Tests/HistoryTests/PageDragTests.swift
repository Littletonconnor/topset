import CoreGraphics
import Testing

@testable import History

@MainActor
@Suite("Page drag")
struct PageDragTests {
    /// What each place in turn reads as, on a page that scrolls `end` points.
    private func read(_ offsets: [CGFloat], end: CGFloat = 600) -> [Bool] {
        let drag = PageDrag()
        return offsets.map { drag.isDown(at: PageDrag.Place(offset: $0, end: end)) }
    }

    @Test("scrolling down reads as down once it is more than a resting finger")
    func down() {
        #expect(read([0, 6, 12, 200]) == [false, false, true, true])
    }

    @Test("turning back reads as up from anywhere on the page")
    func up() {
        #expect(read([0, 300, 295, 285]) == [false, true, true, false])
    }

    @Test("down again after turning back")
    func downAgain() {
        #expect(read([0, 300, 200, 205, 215]) == [false, true, false, false, true])
    }

    @Test("coming back to the middle of a page waits for a scroll")
    func midPage() {
        #expect(read([300, 295, 320]) == [false, false, true])
    }

    @Test("the bounce past the bottom is not turning back")
    func bounce() {
        #expect(read([0, 600, 660, 600]) == [false, true, true, true])
    }

    @Test("the top is never down, pulled past or not")
    func top() {
        #expect(read([0, 100, 0, -40]) == [false, true, false, false])
    }

    @Test("a page that barely scrolls never reads as down")
    func short() {
        #expect(read([0, 20, 40], end: 40) == [false, false, false])
    }
}
