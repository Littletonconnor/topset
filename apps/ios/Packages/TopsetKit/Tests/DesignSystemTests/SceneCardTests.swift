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

    @Test("a choice grows only when its words would reach the ground")
    func choices() {
        #expect(SceneChoice.height(words: 79, isShort: false) == SceneChoice.height)
        #expect(SceneChoice.height(words: 75, isShort: true) == SceneChoice.shortHeight)
        #expect(104 <= SceneChoice.height(words: 104, isShort: false) * SceneChoice.land)
    }

    @Test("the low hills on the words' side start below them")
    func lowHills() {
        let onTheirSide = (LandPainter.farLow + LandPainter.nearLow).filter { $0.x < 0.6 }
        #expect(onTheirSide.count == 4)
        #expect(onTheirSide.allSatisfy { $0.y >= LandPainter.lowSky })
    }

    @Test("every hill on the words' side starts below them")
    func hills() {
        let onTheirSide = (LandPainter.farUnderWords + LandPainter.near).filter { $0.x < 0.6 }
        #expect(!onTheirSide.isEmpty)
        #expect(onTheirSide.allSatisfy { $0.y > SceneSize.sky })
    }
}
