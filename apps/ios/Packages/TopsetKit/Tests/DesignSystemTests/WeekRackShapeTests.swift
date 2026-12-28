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

    @Test("a face and the name under it fit in their row", arguments: [2, 5, 6, 7, 8, 20])
    func names(bars: Int) {
        let shape = WeekRackShape(width: 402, bars: bars, weeks: 13)
        #expect(shape.face + 2 + shape.name < shape.row)
    }

    @Test("a bar counts the weeks that have a plate")
    func count() {
        #expect(WeekRackBar(id: "a", name: "Jo", color: .red, weeks: [true, false, true]).count == 2)
    }

    @Test("the plate is behind the middle of the rack, never taller than it", arguments: [2, 5, 12])
    func plate(bars: Int) {
        let shape = WeekRackShape(width: 402, bars: bars, weeks: 13)
        let picture = CGSize(width: 402, height: shape.height + 300)
        let sun = Landscape.Stage.rack(bars: bars, foot: 52).plate(in: picture)
        #expect(abs(sun.midY - (picture.height - 52 - shape.height / 2)) < 0.01)
        #expect(sun.height <= shape.height)
    }
}
