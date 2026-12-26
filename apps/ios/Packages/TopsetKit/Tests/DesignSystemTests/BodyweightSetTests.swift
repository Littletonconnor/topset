import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Someone doing a set")
struct BodyweightSetTests {
    /// A tile, a card, under a card's words, and a phone's screen with a short and a tall panel.
    private let rooms = [
        PictureRoom(CGSize(width: 214, height: 150), place: .card),
        PictureRoom(CGSize(width: 370, height: 150), place: .card),
        PictureRoom(CGSize(width: 370, height: 162), place: .underWords(height: 104)),
        PictureRoom(CGSize(width: 402, height: 874), place: .screen(covered: 230, words: 170)),
        PictureRoom(CGSize(width: 375, height: 667), place: .screen(covered: 330, words: 160)),
    ]

    @Test("someone doing a set stands between the words and the panel")
    func set() {
        for room in rooms.dropFirst(2) {
            let shape = BodyweightSetShape(room: room)
            #expect(shape.ground < room.foot && shape.ground - shape.layout.figure > room.top)
            #expect(shape.sun.minY > room.top && shape.horizon < shape.ground)
            #expect(abs(shape.layout.ground - shape.ground) < 0.5)
        }
    }
}
