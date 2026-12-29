import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Where bars sit on a rack")
struct RaisedBarShapeTests {
    private let rooms = [
        PictureRoom(CGSize(width: 370, height: 104), place: .card),
        PictureRoom(CGSize(width: 370, height: 150), place: .card),
        PictureRoom(CGSize(width: 370, height: 162), place: .underWords(height: 104)),
        PictureRoom(CGSize(width: 402, height: 874), place: .screen(covered: 260, words: 170)),
    ]

    @Test("a bigger gain is a higher bar, and a slip stays on the start")
    func heights() {
        let shape = RaisedBarShape(highest: 3.2, count: 2, room: rooms[1])
        #expect(shape.height(3.2) < shape.height(1.9))
        #expect(shape.height(-2) == shape.height(0) && shape.height(0) == shape.start)
    }

    @Test("the highest bar and its pin stay in the picture, whatever the gain", arguments: [0, 3.2, 12, 40])
    func fits(highest: Double) {
        for room in rooms {
            for count in [2, 4, 10] {
                let shape = RaisedBarShape(highest: highest, count: count, room: room)
                #expect(shape.height(highest) - PinOutline.height(face: shape.faceSize) > room.top)
                for place in 0..<count {
                    let across = shape.pin(place)
                    #expect(across > 0 && across < room.size.width)
                }
            }
        }
    }

    @Test("the plate behind the rack stays a gap under a card's words", arguments: [68, 104, 120])
    func plate(height: CGFloat) {
        let room = PictureRoom(CGSize(width: 312, height: 190), place: .underWords(height: height))
        let shape = RaisedBarShape(highest: 3, count: 2, room: room)
        #expect(shape.sun.minY >= room.top + RaisedBarShape.gap - 0.001)
    }

    @Test("the rack says percent, or how many when each hole is one new best")
    func labels() {
        #expect([0, 1, 2].map { RaisedBarShape.label($0, countsHoles: false) } == ["Start", "+1%", "+2%"])
        #expect([0, 1, 2].map { RaisedBarShape.label($0, countsHoles: true) } == ["Start", "2", "4"])
    }

    @Test("a hole for every half percent, and only a full screen has them numbered")
    func holes() {
        let card = RaisedBarShape(highest: 2, count: 2, room: rooms[1])
        #expect(card.holes.count == card.most * 2 + 1 && card.labels.isEmpty)
        #expect(RaisedBarShape(highest: 2, count: 2, room: rooms[3]).labels.first == 0)
    }

    @Test("a bar bends more the further it still has to climb, and is straight where it stops")
    func whip() {
        let shape = RaisedBarShape(highest: 4, count: 2, room: rooms[3])
        #expect(shape.whip(from: 4, to: 4) == 0)
        #expect(shape.whip(from: 0, to: 4) >= shape.whip(from: 3.5, to: 4))
        #expect(shape.whip(from: 3.5, to: 4) > 0)
    }
}
