import CoreGraphics
import Testing

@testable import DesignSystem

@Suite("A kettlebell rack")
struct KettlebellRackShapeTests {
    @Test("a shelf's kettlebells stand in order and never run off its end", arguments: [1, 8, 30])
    func bells(count: Int) throws {
        for hasFaces in [true, false] {
            let bells = KettlebellRackShape(width: 370, shelves: 3, hasFaces: hasFaces).bells(count)
            #expect(bells.count == count)
            #expect(zip(bells, bells.dropFirst()).allSatisfy { $0 < $1 })
            #expect(try #require(bells.first) > KettlebellRackShape.margin + (hasFaces ? KettlebellRackShape.face : 0))
            #expect(try #require(bells.last) < 370 - KettlebellRackShape.margin)
        }
    }

    @Test("every shelf is under the one before and inside the rack")
    func shelves() {
        let shape = KettlebellRackShape(width: 370, shelves: 4, hasFaces: false)
        #expect((0..<3).allSatisfy { shape.top($0) < shape.top($0 + 1) })
        #expect(shape.top(3) + KettlebellRackShape.front < shape.height)
        #expect(shape.bells(0).isEmpty)
    }
}
