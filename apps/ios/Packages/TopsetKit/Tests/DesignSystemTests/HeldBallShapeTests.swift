import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Where the ball and its people stand")
struct HeldBallShapeTests {
    /// A tile, a card, under a card's words, and a phone's screen with a short and a tall panel.
    private let rooms = [
        PictureRoom(CGSize(width: 214, height: 150), place: .card),
        PictureRoom(CGSize(width: 370, height: 150), place: .card),
        PictureRoom(CGSize(width: 370, height: 162), place: .underWords(height: 104)),
        PictureRoom(CGSize(width: 402, height: 874), place: .screen(covered: 230, words: 170)),
        PictureRoom(CGSize(width: 375, height: 667), place: .screen(covered: 330, words: 160)),
    ]

    @Test("whoever has the ball and everyone else fit under the words, thrown or held", arguments: [false, true])
    func ball(hasCatcher: Bool) {
        for room in rooms {
            let shape = HeldBallShape(room: room, hasCatcher: hasCatcher)
            let pin = PinOutline.radius(face: shape.faceSize)
            for side in PartnerSide.allCases {
                let head = Partner.head(side, ground: shape.feet(side), unit: shape.unit)
                #expect(head.x - pin > 0 && head.x + pin < room.size.width)
                #expect(head.y - PinOutline.height(face: shape.faceSize) >= room.top)
            }
            for index in 0..<9 {
                let spot = shape.place(index)
                let round = PinOutline.radius(face: spot.face)
                #expect(spot.tip.x - round > 0 && spot.tip.x + round < room.size.width)
            }
            #expect(shape.ground < room.foot && shape.sun.minY >= room.top)
            #expect(shape.ball(thrown: 1).y > room.top)
        }
    }

    @Test("in a narrow picture everyone else stands between the two with the ball")
    func between() {
        let shape = HeldBallShape(
            room: PictureRoom(CGSize(width: 224, height: 212), place: .underWords(height: 140)), hasCatcher: true)
        for index in 0..<2 {
            let tip = shape.place(index).tip
            #expect(tip.x > shape.hands(.me).x && tip.x < shape.hands(.friend).x)
        }
    }
}
