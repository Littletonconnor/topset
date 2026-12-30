import CoreGraphics
import Testing

@testable import DesignSystem

@Suite("A rack of stamped plates")
struct GainRackShapeTests {
    @Test(
        "one shelf up to three plates, then two, the fuller on top",
        arguments: [
            (0, []), (1, [1]), (3, [3]), (4, [2, 2]), (5, [3, 2]), (8, [4, 4]),
        ])
    func shelves(count: Int, shelves: [Int]) {
        #expect(GainRackShape(width: 402, count: count).shelves == shelves)
    }

    @Test("plates never touch and the rack stays inside its room", arguments: 1...8)
    func plates(count: Int) {
        for width in [320, 402, 440] as [CGFloat] {
            let shape = GainRackShape(width: width, count: count)
            #expect(shape.radius * 2 < shape.place(0).column)
            #expect(shape.height <= (count < GainRackShape.splitsFrom ? GainRackShape.short : GainRackShape.tall))
            let last = shape.place(count - 1)
            #expect(last.across + last.column / 2 < width)
            #expect(shape.top(last.shelf) + GainRackShape.front < shape.height)
        }
    }
}
