import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("How a loose rope lies")
struct RopePainterTests {
    @Test("a loose rope keeps its ends and rounds its corners")
    func loose() {
        let corner = CGPoint(x: 0, y: 40)
        let rope = RopePainter.loose([.zero, corner, CGPoint(x: 40, y: 40)])
        #expect(rope.first == .zero)
        #expect(rope.last == CGPoint(x: 40, y: 40))
        #expect(!rope.contains(corner))
        #expect(rope.allSatisfy { $0.x >= 0 && $0.y <= 40 })
    }

    @Test("a straight piece stays as it is")
    func straight() {
        let ends = [CGPoint.zero, CGPoint(x: 10, y: 0)]
        #expect(RopePainter.loose(ends) == ends)
    }
}
