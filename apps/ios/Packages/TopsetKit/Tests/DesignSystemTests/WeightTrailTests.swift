import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Body weight on a trail")
struct WeightTrailTests {
    private let size = CGSize(width: 361, height: WeightTrail.height)

    private func shape(from start: Double, to end: Double, _ values: [Double]) -> WeightTrailShape {
        WeightTrailShape(
            size: size,
            marks: values.enumerated().map { .init(along: Double($0.offset) / 12, value: $0.element) },
            course: .init(start: start, end: end, reach: 1.4))
    }

    @Test(
        "everything stays between the sky and the dates",
        arguments: [
            (180, 185.5, [180, 181, 184]), (180, 180, [180.2]), (184, 171, [184, 181, 179, 190]),
        ])
    func inside(start: Double, end: Double, values: [Double]) {
        let shape = shape(from: start, to: end, values)
        let heights = shape.path.map(\.y) + values.map { shape.point(0, $0).y }
        for height in heights { #expect(height > 40 && height < size.height - WeightTrailShape.ground) }
    }

    @Test("a disc a week's swing off the course is at the trail's edge")
    func edge() {
        let shape = shape(from: 180, to: 186, [180])
        #expect(abs(shape.point(0, 180).y - shape.point(0, 181.4).y - shape.width / 2) < 0.01)
    }

    @Test("a level trail leaves room for the land")
    func level() {
        #expect(shape(from: 180, to: 180, [180]).width < 40)
    }

    @Test("a slope ends as high as it says", arguments: TrailSlope.allCases)
    func slope(slope: TrailSlope) {
        let rise = SlopeScene.height(at: 0, slope: slope) - SlopeScene.height(at: 1, slope: slope)
        #expect(abs(rise - slope.rise) < 0.001)
    }
}
