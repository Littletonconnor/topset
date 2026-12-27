import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("The trail to the horizon")
struct TrailDepthTests {
    private func trail(_ furthest: Double) -> TrailDepth {
        TrailDepth(size: CGSize(width: 402, height: 874), horizon: 290, foot: 690, furthest: furthest)
    }

    @Test("further is higher up and smaller, and nobody reaches the horizon", arguments: [1000, 14_800, 200_000])
    func further(metres: Double) {
        let trail = trail(metres)
        let near = trail.depth(metres / 2)
        let far = trail.depth(metres)
        #expect(trail.point(far).y < trail.point(near).y)
        #expect(trail.point(far).y > trail.horizon)
        #expect(trail.scale(far) < trail.scale(near))
        #expect(trail.point(0).y == 690)
    }

    @Test(
        "the path runs off the bottom of the picture, however tall the panel over it", arguments: [420, 560, 690, 860])
    func edge(foot: CGFloat) {
        let trail = TrailDepth(size: CGSize(width: 402, height: 874), horizon: 290, foot: foot, furthest: 5000)
        #expect(trail.point(trail.edge).y >= 874)
    }

    @Test("nobody at the start is under the panel, and a tall one leaves them ground to stand on")
    func aboveThePanel() {
        for covered: CGFloat in [180, 340, 420] {
            #expect(TrailDepth.foot(height: 874, covered: covered) < 874 - covered)
        }
        let foot = TrailDepth.foot(height: 874, covered: 700)
        #expect(foot - PinOutline.height(face: 50) > 874 * 0.33)
    }

    @Test("whoever passes a flag stands beyond it, short of the horizon", arguments: [120, 300])
    func passed(furthest: Double) {
        let size = CGSize(width: 402, height: 874)
        let trail = TrailDepth(size: size, horizon: 290, foot: 690, furthest: furthest, finish: 100)
        let pin = trail.point(trail.depth(furthest))
        #expect(pin.y < trail.point(trail.depth(100)).y - 20)
        #expect(pin.y > trail.horizon)
    }

    @Test("a face far ahead is still big enough to know")
    func faces() {
        #expect(trail(5000).face(50, at: 0.86) >= 32)
        #expect(trail(5000).face(50, at: 0) == 50)
    }
}
