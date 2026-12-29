import CoreGraphics
import Testing

@testable import DesignSystem

@Suite("A lift's loading pins")
struct LoadPinsShapeTests {
    private func pin(_ value: Double, added: Double = 0, plate: Double = 10) -> LoadPins.Pin {
        LoadPins.Pin(id: 0, value: value, added: added, tallest: 215, plate: plate)
    }

    @Test("pins stand in order and leave the lifter's ground clear", arguments: [1, 4, 8, 12])
    func across(count: Int) {
        for width: CGFloat in [375, 402, 440] {
            let shape = LoadPinsShape(width: width, pins: count)
            let across = (0..<count).map(shape.across)
            #expect(zip(across, across.dropFirst()).allSatisfy { $1 - $0 > shape.plate })
            #expect(LoadPins.leading + shape.reach <= width - LoadPinsShape.trailing + 0.01)
            let room = LoadPins.room(beside: count, width: width)
            #expect(room.middle - room.figure / 2 >= LoadPins.leading + shape.reach)
            #expect(room.middle + room.figure / 2 <= width)
        }
    }

    @Test("a stack is as tall as its weight, whatever its plates round to")
    func tall() throws {
        let shape = LoadPinsShape(width: 402, pins: 6)
        func height(_ value: Double) throws -> CGFloat {
            let plates = shape.plates(pin(value))
            let (low, high) = (try #require(plates.first), try #require(plates.last))
            return low.upperBound - high.lowerBound
        }
        let full = try height(215)
        let near = try height(212)
        let half = try height(107.5)
        #expect(full > near)
        #expect(abs(half * 2 - full) < 2)
    }

    @Test("what was added is on top, and always shows")
    func added() throws {
        let light = pin(215, added: 1)
        #expect(light.plates == 22 && light.added == 1)
        let plates = LoadPinsShape(width: 402, pins: 6).plates(light)
        #expect(plates.count == 22)
        #expect(zip(plates, plates.dropFirst()).allSatisfy { $0.lowerBound >= $1.upperBound - 0.01 })
        let top = try #require(plates.last)
        #expect(top.upperBound - top.lowerBound >= 2)
        #expect(pin(20, added: 20).added == 2)
    }

    @Test("nothing lifted is a bare pin")
    func bare() {
        #expect(LoadPinsShape(width: 402, pins: 6).plates(pin(0)).isEmpty)
        #expect(LoadPins.Pin(id: 0, value: 0, added: 0, tallest: 0, plate: 1).plates == 0)
        #expect(LoadPinsShape(width: 402, pins: 0).reach == 0)
    }
}
