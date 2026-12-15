import DesignSystem
import Testing

@testable import AppFeature

@Suite("AppTab")
struct AppTabTests {
    @Test("four labelled tabs, in the order the design shows them")
    func order() {
        #expect(AppTab.allCases.map(\.title) == ["Today", "Programs", "History", "You"])
    }

    @Test("every tab draws Topset's glyph, outlined and filled when selected")
    func symbols() {
        for tab in AppTab.allCases {
            #expect(Glyph.names.contains(tab.symbol(selected: false)))
            #expect(Glyph.names.contains(tab.symbol(selected: true)))
            #expect(tab.symbol(selected: true) == tab.symbol(selected: false) + ".fill")
        }
    }
}
