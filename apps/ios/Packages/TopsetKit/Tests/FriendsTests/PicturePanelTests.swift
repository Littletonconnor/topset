import CoreGraphics
import DesignSystem
import Testing

@testable import Friends

@MainActor
@Suite("The card at the foot of a picture")
struct PicturePanelTests {
    @Test("with a workout or walk under way, the card stands clear of its bar and is as narrow")
    func aboveTheBar() {
        let alone = PanelPlace(aboveBar: false)
        let live = PanelPlace(aboveBar: true)
        #expect(alone.gap == 0)
        #expect(live.gap == Space.s2)
        #expect(live.side > alone.side)
    }

    @Test("the picture keeps its faces above the card and the bar")
    func covered() {
        #expect(PanelPlace(aboveBar: false).covered(height: 150, inset: 34) == 184)
        #expect(PanelPlace(aboveBar: true).covered(height: 100, inset: 84) == 192)
        #expect(PanelPlace(aboveBar: false).covered(height: 150, inset: 0) == 150 + Space.s6)
    }
}
