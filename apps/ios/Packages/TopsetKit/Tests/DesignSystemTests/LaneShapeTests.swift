import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Where everyone is on a track")
struct LaneShapeTests {
    private let rooms = [
        PictureRoom(CGSize(width: 370, height: 104), place: .card),
        PictureRoom(CGSize(width: 370, height: 150), place: .card),
        PictureRoom(CGSize(width: 370, height: 162), place: .underWords(height: 104)),
        PictureRoom(CGSize(width: 402, height: 874), place: .screen(covered: 260, words: 170)),
    ]

    @Test("more minutes is further up and smaller, and whoever leads stays under the horizon")
    func order() {
        for room in rooms {
            let shape = LaneShape(most: 140, lanes: 3, room: room)
            #expect(shape.point(0.5, 140).y < shape.point(0.5, 60).y)
            #expect(shape.face(140) <= shape.face(60))
            #expect(shape.point(0.5, 140).y > shape.horizon)
        }
    }

    @Test("the leader's pin stays in the picture", arguments: [2, 5, 10])
    func fits(lanes: Int) {
        for room in rooms {
            let shape = LaneShape(most: 95, lanes: lanes, room: room)
            for lane in 0..<lanes {
                let tip = shape.point(CGFloat(lane) + 0.5, 95)
                #expect(tip.y - PinOutline.height(face: shape.face(95)) > room.top)
                #expect(tip.x > 0 && tip.x < room.size.width)
            }
        }
    }

    @Test("a line every half hour, and never a crowd of them")
    func marks() {
        #expect(LaneShape(most: 95, lanes: 2, room: rooms[1]).marks == [0, 30, 60, 90])
        #expect(LaneShape(most: 2000, lanes: 2, room: rooms[1]).marks.count <= 7)
    }

    @Test("a line's label moves over when the last lane's pin would cover it")
    func labels() {
        // Lanes narrower than a pin.
        let shape = LaneShape(most: 95, lanes: 5, room: rooms[3])
        let clear = shape.label(60, clearOf: 0)
        #expect(clear.x == shape.point(5, 60).x + 9)
        #expect(shape.label(30, clearOf: 20).x > shape.label(30, clearOf: 95).x - 0.001)
        #expect(shape.label(60, clearOf: 55).x > clear.x)
    }
}
