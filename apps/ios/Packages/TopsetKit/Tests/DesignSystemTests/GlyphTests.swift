import Testing
import UIKit

@testable import DesignSystem

@Suite("Glyph")
struct GlyphTests {
    @Test("every named glyph is a symbol in the asset catalog")
    func everyNameLoads() {
        for name in Glyph.names {
            #expect(UIImage(named: name, in: Glyph.bundle, with: nil) != nil, "\(name) is missing")
        }
    }

    @Test("the outline and filled tab glyphs are both drawn")
    func tabsHaveFilledForms() {
        for name in ["house", "list.bullet.rectangle", "calendar", "person"] {
            #expect(Glyph.names.contains(name))
            #expect(Glyph.names.contains(name + ".fill"))
        }
    }

    @Test("the Apple logo stays Apple's own symbol")
    func appleLogoIsSystem() {
        #expect(!Glyph.names.contains("apple.logo"))
    }
}
