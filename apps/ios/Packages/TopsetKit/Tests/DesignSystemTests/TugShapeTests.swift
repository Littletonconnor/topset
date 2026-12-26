import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Where a tug of war stands")
struct TugShapeTests {
    /// A card's two heights, under a card's words, and a phone's screen with a short and a tall panel.
    private let rooms = [
        PictureRoom(CGSize(width: 370, height: 104), place: .card),
        PictureRoom(CGSize(width: 370, height: 150), place: .card),
        PictureRoom(CGSize(width: 370, height: 162), place: .underWords(height: 104)),
        PictureRoom(CGSize(width: 402, height: 874), place: .screen(covered: 260, words: 170)),
        PictureRoom(CGSize(width: 375, height: 667), place: .screen(covered: 330, words: 160)),
    ]

    @Test("everyone and their pins stay in the picture, however far the rope is pulled", arguments: 1...5)
    func fits(count: Int) {
        for room in rooms {
            let shape = TugShape(left: count, right: count, room: room)
            for side in PartnerSide.allCases {
                let head = Partner.head(
                    side, ground: shape.feet(side, count - 1), unit: shape.unit, lean: TugShape.lean)
                let round = PinOutline.radius(face: shape.faceSize)
                for pull in [-1.0, 1] {
                    let across = head.x + shape.moved(pull)
                    #expect(across - round > 0 && across + round < room.size.width)
                }
                #expect(head.y - PinOutline.height(face: shape.faceSize) > room.top)
            }
            #expect(shape.ground < room.foot)
        }
    }

    @Test("the rope goes toward whoever pulls, and stops at the end")
    func moves() {
        let shape = TugShape(left: 1, right: 1, room: rooms[1])
        #expect(shape.moved(-0.5) < 0 && shape.moved(0) == 0)
        #expect(shape.moved(3) == shape.moved(1))
    }
}
