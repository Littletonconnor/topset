import Testing

@testable import Logging

@Suite("Swipe to delete a set")
struct SwipeToDeleteTests {
    @Test("the cells take taps only while the row sits closed and still")
    func tapsOnlyWhenClosed() {
        #expect(SwipeToDelete.isTappable(dragging: false, ending: false, offset: 0))
        #expect(!SwipeToDelete.isTappable(dragging: true, ending: false, offset: 0))
        #expect(!SwipeToDelete.isTappable(dragging: true, ending: false, offset: -40))
        #expect(!SwipeToDelete.isTappable(dragging: false, ending: true, offset: 0))
        #expect(!SwipeToDelete.isTappable(dragging: false, ending: false, offset: -SwipeToDelete.width))
    }

    @Test("a drag the system cancels partway puts the row back where it rested")
    func cancelledDrag() {
        let width = SwipeToDelete.width
        #expect(SwipeToDelete.needsSettling(offset: -40, isOpen: false))
        #expect(SwipeToDelete.needsSettling(offset: -width + 30, isOpen: true))
        #expect(!SwipeToDelete.needsSettling(offset: 0, isOpen: false))
        #expect(!SwipeToDelete.needsSettling(offset: -width, isOpen: true))
    }

    @Test("a swipe past half the button opens it, a shorter one closes, a long one deletes")
    func settles() {
        let width = SwipeToDelete.width
        let open = SwipeToDelete.settle(offset: -width / 2 - 6, translation: -width / 2 - 6)
        #expect(open.offset == -width)
        #expect(!open.deletes)

        let closed = SwipeToDelete.settle(offset: -30, translation: -30)
        #expect(closed.offset == 0)
        #expect(!closed.deletes)

        let gone = SwipeToDelete.settle(offset: -width * 2.6, translation: -width * 2.6)
        #expect(gone.deletes)
        #expect(gone.offset == 0)
    }

    @Test("a swipe back on an open row closes it")
    func swipeBackCloses() {
        let width = SwipeToDelete.width
        let back = SwipeToDelete.settle(offset: -width + 60, translation: 60)
        #expect(back.offset == 0)
        #expect(!back.deletes)
    }
}
