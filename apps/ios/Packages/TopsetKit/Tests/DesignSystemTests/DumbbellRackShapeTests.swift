import SwiftUI
import Testing

@testable import DesignSystem

@Suite("A dumbbell rack")
struct DumbbellRackShapeTests {
    @Test("the dumbbells fill three shelves, the shorter ones lower")
    func shelves() {
        #expect(DumbbellRackShape(width: 393, count: 20).shelves == [7, 7, 6])
        #expect(DumbbellRackShape(width: 393, count: 1).shelves == [1, 0, 0])
    }

    @Test("a full rack's heads don't touch", arguments: [320.0, 393])
    func room(width: Double) {
        let shape = DumbbellRackShape(width: width, count: DumbbellRackShape.most)
        let step = shape.across(1, of: 9) - shape.across(0, of: 9)
        #expect(shape.radius(2) * 2 < step)
        #expect(shape.across(8, of: 9) + shape.radius(2) < width - DumbbellRackShape.margin)
    }
}
