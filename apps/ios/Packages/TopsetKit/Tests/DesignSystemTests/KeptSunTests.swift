import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("The sun that is kept up")
struct KeptSunTests {
    /// A tile, a card, under a card's words, and a phone's screen with a short and a tall panel.
    private let rooms = [
        PictureRoom(CGSize(width: 214, height: 150), place: .card),
        PictureRoom(CGSize(width: 370, height: 150), place: .card),
        PictureRoom(CGSize(width: 370, height: 162), place: .underWords(height: 104)),
        PictureRoom(CGSize(width: 402, height: 874), place: .screen(covered: 230, words: 170)),
        PictureRoom(CGSize(width: 375, height: 667), place: .screen(covered: 330, words: 160)),
    ]

    @Test("the sun is under the words at its highest, over the hills at 0 and gone once it is down")
    func sun() {
        for room in rooms {
            let shape = KeptSunShape(room: room)
            #expect(shape.sun(1).minY >= room.top && shape.sun(2) == shape.sun(1))
            #expect(shape.sun(0.4).minY > shape.sun(0.6).minY)
            #expect(shape.sun(0).midY < shape.horizon && shape.down.minY > shape.horizon)
            #expect(shape.sinks(from: 0.9, to: 0.5) && !shape.sinks(from: 0.5, to: 0.5))
        }
    }
}
