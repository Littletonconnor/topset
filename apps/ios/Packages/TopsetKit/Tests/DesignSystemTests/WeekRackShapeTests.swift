import CoreGraphics
import Testing

@testable import DesignSystem

@Suite("The rack of weeks")
struct WeekRackShapeTests {
    @Test("every plate sits on its bar, clear of the face and the number", arguments: [CGFloat(320), 402, 440])
    func plates(width: CGFloat) {
        let shape = WeekRackShape(width: width, bars: 5, weeks: 13)
        let first = shape.plate(bar: 0, week: 0)
        let last = shape.plate(bar: 0, week: 12)
        #expect(first.minX >= 36 + shape.face / 2)
        #expect(last.maxX <= width - 40)
        #expect(first.maxX < shape.plate(bar: 0, week: 1).minX)
        #expect(first.midY == shape.middle(0))
    }

    @Test("many people have lower bars, and no two bars' plates touch", arguments: [2, 5, 7, 12, 20])
    func many(bars: Int) {
        let shape = WeekRackShape(width: 402, bars: bars, weeks: 13)
        #expect(shape.plate(bar: 0, week: 0).maxY < shape.plate(bar: 1, week: 0).minY)
        #expect(shape.plate(bar: bars - 1, week: 0).maxY < shape.height)
    }

    @Test("a bar counts the weeks that have a plate")
    func count() {
        #expect(WeekRackBar(id: "a", color: .red, weeks: [true, false, true]).count == 2)
    }
}
