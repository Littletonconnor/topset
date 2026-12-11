import CoreGraphics
import Testing

@testable import Widgets

struct SparklineTests {
    @Test func putsTheHighestValueAtTheTop() {
        let points = Sparkline.points([100, 150, 125], in: CGSize(width: 106, height: 56))
        #expect(points.map(\.x) == [3, 53, 103])
        #expect(points.map(\.y) == [53, 3, 28])
    }

    @Test func drawsAFlatLineThroughTheMiddle() {
        let points = Sparkline.points([200, 200], in: CGSize(width: 20, height: 20))
        #expect(points.map(\.y) == [10, 10])
        #expect(Sparkline.points([200], in: CGSize(width: 20, height: 20)).isEmpty)
    }
}
