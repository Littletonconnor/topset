import CoreGraphics
import Testing

@testable import DesignSystem

@Suite("Scene cards")
struct SceneCardTests {
    @Test("a short title keeps the usual height")
    func short() {
        #expect(SceneSize.card.height(words: 64) == 132)
        #expect(SceneSize.strip.height(words: 40) == 88)
    }

    @Test("a face over a name makes the scene taller, so the name ends above the hills")
    func tall() {
        let height = SceneSize.card.height(words: 114)
        #expect(height > 132)
        #expect(114 <= height * SceneSize.sky)
    }
}
