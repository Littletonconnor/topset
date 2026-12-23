import CoreGraphics
import Testing

@testable import DesignSystem

@Suite("Page width")
struct ViewPageWidthTests {
    @Test("an iPhone keeps its full width and a wide display centres one column")
    func margin() {
        #expect(PageColumn.margin(in: 402) == 0)
        #expect(PageColumn.margin(in: 600) == 0)
        #expect(PageColumn.margin(in: 760) == 80)
    }
}
