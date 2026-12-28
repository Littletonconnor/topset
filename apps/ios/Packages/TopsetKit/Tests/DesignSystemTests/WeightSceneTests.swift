import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("The lifter beside the weight")
struct WeightSceneTests {
    @Test("the lifter stands clear of the edge and of the weight on every iPhone", arguments: [335, 343, 370, 408])
    func clear(width: CGFloat) {
        let size = CGSize(width: width, height: 148)
        let layout = WeightSceneLayout.lifter(in: size)
        let left = layout.place(feet: 1).width
        #expect(left > 4)
        #expect(left + layout.figure < WeightSceneLayout.gear(in: size) + 12)
    }

    @Test("the plate in the sky is behind the middle of the weight and inside the picture")
    func sun() {
        let size = CGSize(width: 370, height: 148)
        let sun = WeightSceneLayout.sun(in: size)
        #expect(sun.minY > 0 && sun.maxX < size.width)
        #expect(sun.midX == (WeightSceneLayout.gear(in: size) + size.width) / 2)
    }
}
