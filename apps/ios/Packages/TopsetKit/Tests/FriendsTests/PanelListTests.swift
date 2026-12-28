import CoreGraphics
import Testing

@testable import Friends

@Suite("The list of people over a picture")
struct PanelListTests {
    @Test("six people all show, and more scroll with half a row to say so")
    func room() {
        #expect(PanelRoom.height(5, rowHeight: 44) == nil)
        #expect(PanelRoom.height(6, rowHeight: 44) == nil)
        #expect(PanelRoom.height(7, rowHeight: 44) == 5.5 * 44)
        #expect(PanelRoom.height(10, rowHeight: 44) == 5.5 * 44)
    }

    @Test("larger text shows fewer at once, in the same room")
    func largeText() {
        #expect(PanelRoom.height(4, rowHeight: 60) == nil)
        #expect(PanelRoom.height(5, rowHeight: 60) == 3.5 * 60)
        #expect(PanelRoom.height(10, rowHeight: 60) == 3.5 * 60)
    }
}
