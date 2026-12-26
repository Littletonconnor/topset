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

    @Test(
        "words end before the plate on every phone, however tall they make the card", arguments: [288, 343, 361, 408])
    func wordsBesideThePlate(width: CGFloat) {
        for size in [SceneSize.card, .strip, .moving] {
            let heights: [CGFloat] = [size.height, 200, 260]
            for height in heights {
                let layout = LiftSceneLayout(
                    size: CGSize(width: width, height: height), across: size.across, tallest: size.lifter)
                #expect(size.words(in: width) <= layout.sun.minX)
            }
        }
    }

    @Test("a choice's words end above the floor")
    func choiceFloor() {
        for place in [ScenePlace.land, .gym, .treadmill] {
            let layout = LiftSceneLayout(
                size: CGSize(width: 361, height: SceneChoice.height), across: 0.76, place: place, leading: .openSky)
            #expect(layout.floor >= SceneChoice.height * SceneChoice.land)
        }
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

    @Test("on the Lock Screen only sky is behind the words: no hill, window bar or floor", arguments: [360, 408])
    func openSky(width: CGFloat) {
        let size = CGSize(width: width, height: 136)
        // The words end 198 in and, from 8 down, 112 down.
        for peak in LandPainter.farPastWords + LandPainter.nearPastWords {
            #expect(peak.x * width - peak.left * size.height > 195)
        }
        for place in [ScenePlace.land, .gym, .treadmill] {
            let layout = LiftSceneLayout(size: size, across: 0.67, share: 0.76, place: place, leading: .openSky)
            #expect(layout.windowBars.allSatisfy { $0 * width > 198 })
            // The window's sill is 3 above the floor.
            #expect(layout.floor - 3 > 112)
        }
    }

    @Test("every hill on the words' side starts below them")
    func hills() {
        let onTheirSide = (LandPainter.farUnderWords + LandPainter.near).filter { $0.x < 0.6 }
        #expect(!onTheirSide.isEmpty)
        #expect(onTheirSide.allSatisfy { $0.y > SceneSize.sky })
    }
}
