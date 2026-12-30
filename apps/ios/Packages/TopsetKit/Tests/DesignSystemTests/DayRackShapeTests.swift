import CoreGraphics
import Testing

@testable import DesignSystem

@Suite("A rack of days")
struct DayRackShapeTests {
    @Test("the days stay between the posts, past the faces", arguments: [320, 370, 440])
    func columns(width: CGFloat) {
        for hasFaces in [true, false] {
            let shape = DayRackShape(width: width, columns: 7, shelves: 5, hasFaces: hasFaces)
            #expect(shape.across(0) - shape.column / 2 > (hasFaces ? 24 + DayRackShape.face : 24))
            #expect(shape.across(6) + shape.column / 2 <= width - 24)
        }
    }

    @Test(
        "what stands on a shelf fits its day and never reaches the shelf above",
        arguments: [RackItem.kettlebell, .shoe, .boot, .wheel, .goggles, .stopwatch])
    func items(item: RackItem) {
        for hasFaces in [true, false] {
            let shape = DayRackShape(width: 370, columns: 7, shelves: 6, hasFaces: hasFaces)
            #expect(shape.scale(item) * item.tall < shape.step - DayRackShape.front)
            #expect(shape.scale(item) * item.apart < shape.column)
            #expect(shape.scale(item) > 0.6)
        }
    }

    @Test("the last shelf is inside the rack")
    func shelves() {
        let shape = DayRackShape(width: 370, columns: 7, shelves: 6, hasFaces: false)
        #expect(shape.top(5) + DayRackShape.front < shape.height)
    }
}
