import CoreGraphics
import Testing

@testable import DesignSystem

@Suite("The trail at the top of Cardio")
struct TrailSceneTests {
    @Test("the way behind the lifter rises a little and meets the ground at their feet")
    func line() {
        #expect(TrailLine.height(at: 300, here: 300, ground: 370) == 370)
        #expect(TrailLine.height(at: 380, here: 300, ground: 370) == 370)
        for across in stride(from: 0, to: 300, by: 20) as StrideTo<CGFloat> {
            let height = TrailLine.height(at: across, here: 300, ground: 370)
            #expect(height <= 370 && height > 345)
        }
    }

    @Test("the words' half of the sky is clear of the plate on every iPhone", arguments: [375, 402, 440] as [CGFloat])
    func plate(width: CGFloat) {
        let layout = LiftSceneLayout(
            size: CGSize(width: width, height: 420), across: TrailScene.across, share: 0.8,
            clear: 24 + TrailScene.front, tallest: TrailScene.figure)
        #expect(layout.sun.minX >= width * 0.5 - 6)
        #expect(layout.ground < 420 - 24)
        #expect(layout.figure == TrailScene.figure)
    }
}
