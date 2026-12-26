import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("The bingo card")
struct BingoCardTests {
    /// A tile, a card, under a card's words, and a phone's screen with a short and a tall panel.
    private let rooms = [
        PictureRoom(CGSize(width: 214, height: 150), place: .card),
        PictureRoom(CGSize(width: 370, height: 150), place: .card),
        PictureRoom(CGSize(width: 370, height: 162), place: .underWords(height: 104)),
        PictureRoom(CGSize(width: 402, height: 874), place: .screen(covered: 230, words: 170)),
        PictureRoom(CGSize(width: 375, height: 667), place: .screen(covered: 330, words: 160)),
    ]

    @Test("the bingo card stands between the words and the panel, with nine squares in it")
    func bingo() {
        for room in rooms {
            let shape = BingoCardShape(room: room)
            #expect(shape.card.minY >= room.top && shape.card.maxY < room.foot)
            #expect(shape.card.minX > 0 && shape.card.maxX < room.size.width)
            let (first, last) = (shape.square(0), shape.square(8))
            #expect(first.minX > shape.card.minX && first.minY > shape.card.minY)
            #expect(last.maxX < shape.card.maxX && last.maxY < shape.card.maxY)
            #expect(!shape.square(0).intersects(shape.square(4)))
        }
    }
}
