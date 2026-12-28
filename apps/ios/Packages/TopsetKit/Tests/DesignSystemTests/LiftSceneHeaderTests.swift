import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("A card's lift scene")
struct LiftSceneHeaderTests {
    @Test("a short title keeps the usual height, and a long one ends above the hills")
    func height() {
        #expect(LiftSceneHeader.height(words: 72) == LiftSceneHeader.height)
        #expect(LiftSceneHeader.height(words: 140) * SceneSize.sky >= 140)
    }
}
