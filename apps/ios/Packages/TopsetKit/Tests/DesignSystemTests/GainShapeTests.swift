import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Two gains from the same start")
struct GainShapeTests {
    private func shape(_ mine: Double, _ theirs: Double, along: Double = 0.6) -> GainShape {
        let line = { (id: String, gain: Double) in
            GainLine(id: id, color: .blue, points: [.start, .init(along: along, gain: gain)])
        }
        return GainShape(
            size: CGSize(width: 370, height: 300), lines: [line("me", mine), line("r", theirs)], faceSize: 34,
            labelled: true)
    }

    @Test("both start at one point, and the bigger gain ends higher")
    func higher() {
        let shape = shape(3.2, 1.9)
        #expect(shape.point(.start) == CGPoint(x: shape.left, y: 264))
        #expect(shape.end(of: shape.lines[0]).y < shape.end(of: shape.lines[1]).y)
    }

    @Test("the grid ends on an even percent past the biggest gain")
    func ticks() {
        #expect(shape(0.4, 0).ticks == [0, 2, 4])
        #expect(shape(6.2, 1).ticks == [0, 4, 8])
    }

    @Test("two level faces stand side by side, never one on the other")
    func level() {
        for along in [0.0, 0.6, 1] {
            let shape = shape(2, 2, along: along)
            let gap = abs(shape.end(of: shape.lines[0]).x - shape.end(of: shape.lines[1]).x)
            #expect(gap > 24)
        }
    }

    @Test("a lift that slipped stays on the start line")
    func slipped() {
        #expect(shape(-2, 1).point(.init(along: 1, gain: -2)).y == shape(-2, 1).point(.init(along: 1, gain: 0)).y)
    }
}
