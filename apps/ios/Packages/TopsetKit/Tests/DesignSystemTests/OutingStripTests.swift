import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("A run or walk as a stretch of land")
struct OutingStripTests {
    @Test("is as long as its share, with room for the lifter")
    func width() {
        #expect(OutingStrip.width(share: 0.5, room: 300) == 150)
        #expect(OutingStrip.width(share: 0.01, room: 300) == 48)
        #expect(OutingStrip.width(share: 2, room: 300) == 300)
    }
}
