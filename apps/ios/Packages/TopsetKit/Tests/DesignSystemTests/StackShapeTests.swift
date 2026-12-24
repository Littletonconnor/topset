import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("A block as stacks of plates")
struct StackShapeTests {
    @Test(
        "a full stack stays on its pin, clear of the words over it and the numbers under it",
        arguments: [(1, 1), (4, 3), (8, 5), (12, 6), (16, 7)])
    func inside(weeks: Int, planned: Int) {
        let shape = StackShape(size: CGSize(width: 358, height: 224), weeks: weeks, planned: planned)
        #expect(shape.top >= 84)
        for week in 1...weeks {
            let foot = shape.plate(week: week, place: 0, easy: false)
            let head = shape.plate(week: week, place: planned - 1, easy: false)
            #expect(foot.maxY <= shape.ground && head.minY > shape.top)
            #expect(foot.minX >= 0 && foot.maxX <= 358)
            #expect(foot.width < shape.column)
        }
    }

    @Test("an easy week's plates are smaller, on the same pin")
    func easy() {
        let shape = StackShape(size: CGSize(width: 358, height: 224), weeks: 8, planned: 4)
        let (full, light) = (
            shape.plate(week: 4, place: 0, easy: false), shape.plate(week: 4, place: 0, easy: true)
        )
        #expect(light.width < full.width)
        #expect(abs(light.midX - full.midX) < 0.001)
    }
}
