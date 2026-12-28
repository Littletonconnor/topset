import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Where playing cards go")
struct CardDeckShapeTests {
    /// A tile, a card under its words, and a phone screen with a short and a tall panel.
    private let rooms = [
        PictureRoom(CGSize(width: 224, height: 212), place: .underWords(height: 138)),
        PictureRoom(CGSize(width: 370, height: 192), place: .underWords(height: 120)),
        PictureRoom(CGSize(width: 402, height: 874), place: .screen(covered: 130, words: 170)),
        PictureRoom(CGSize(width: 375, height: 667), place: .screen(covered: 330, words: 160)),
    ]

    @Test("one card or a fan of four stays between the words and the panel", arguments: [1, 4])
    func cards(count: Int) {
        for room in rooms {
            let shape = CardDeckShape(room: room, count: count)
            for index in 0..<count {
                let place = shape.place(index)
                let half = shape.width * CardDeckShape.tall / 2
                #expect(place.y - half > room.top && place.y + half < room.foot)
                #expect(place.x - shape.width / 2 > 0 && place.x + shape.width / 2 < room.size.width)
            }
        }
    }

    @Test("a fan turns out to both sides")
    func turns() {
        let shape = CardDeckShape(room: rooms[0], count: 4)
        #expect(shape.turn(0) == -shape.turn(3) && shape.turn(0) < 0)
    }

    @Test("a pack thins with its last cards, and an empty one shows no edges")
    func pack() {
        let shape = CardDeckShape(room: rooms[0], count: 1)
        #expect(shape.pack(40) == CardDeckShape.mostEdges)
        #expect(shape.pack(3) == 3)
        #expect(shape.pack(-1) == 0)
    }
}
