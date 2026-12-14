import Testing
import UIKit

@testable import DesignSystem

@Suite("Glyph")
struct GlyphTests {
    /// Toolbars, menus and list rows ask for the small or large scale; a
    /// symbol drawn only at medium shows nothing there.
    @Test("every named glyph is a symbol in the asset catalog, at every scale")
    func everyNameLoads() {
        for name in Glyph.names {
            #expect(UIImage(named: name, in: Glyph.bundle, with: nil) != nil, "\(name) is missing")
            for scale in [UIImage.SymbolScale.small, .large] {
                #expect(
                    UIImage(named: name, in: Glyph.bundle, with: UIImage.SymbolConfiguration(scale: scale)) != nil,
                    "\(name) has no \(scale == .small ? "small" : "large") scale (needs Regular-S and Regular-L)")
            }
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
