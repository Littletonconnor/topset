import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("A move and its scoreboard")
struct ScoredMoveShapeTests {
    /// A tile, a card under its words, and a phone screen with a short and a tall panel.
    private let rooms = [
        PictureRoom(CGSize(width: 224, height: 212), place: .underWords(height: 138)),
        PictureRoom(CGSize(width: 370, height: 192), place: .underWords(height: 120)),
        PictureRoom(CGSize(width: 402, height: 874), place: .screen(covered: 130, words: 170)),
        PictureRoom(CGSize(width: 375, height: 667), place: .screen(covered: 330, words: 160)),
    ]

    @Test("the lifter stands between the words and the panel", arguments: ["push-up", "bench-press-barbell", "run"])
    func lifter(drawing: String) throws {
        let feet = DrawingFeet.height(of: drawing)
        for room in rooms {
            let shape = ScoredMoveShape(room: room, scores: 0, isOnTrack: drawing == "run", feet: feet)
            let lifter = try #require(shape.lifter)
            #expect(lifter.ground < room.foot && lifter.ground - lifter.figure * feet >= room.top)
            #expect(shape.horizon < lifter.ground && shape.horizon > room.top)
            #expect((shape.track != nil) == (drawing == "run"))
            if let track = shape.track { #expect(track.minY < lifter.ground && track.maxY > lifter.ground) }
        }
    }

    @Test("a board and its pins fit under the words, over the lifter or alone on a card", arguments: [2, 4])
    func board(count: Int) throws {
        for room in rooms {
            let shape = ScoredMoveShape(room: room, scores: count, isOnTrack: false, feet: 0.6)
            let board = try #require(shape.board)
            #expect(board.card(0).minY - 17 * board.unit - PinOutline.height(face: board.faceSize) >= room.top)
            #expect(board.frame.minX > 0 && board.frame.maxX < room.size.width)
            #expect(board.frame.maxY + board.legs < room.foot && board.card(count - 1).maxX < board.frame.maxX)
            if let lifter = shape.lifter { #expect(lifter.ground - lifter.figure * 0.6 > board.frame.maxY) }
            #expect((shape.lifter == nil) == (room.isCard || room.height < 330))
        }
    }

    @Test("the marks under the cards make the board taller, still inside the picture")
    func marks() throws {
        for room in rooms {
            let board = { ScoredMoveShape(room: room, scores: 2, isOnTrack: false, feet: 0.6, hasMarks: $0).board }
            let marked = try #require(board(true))
            let plain = try #require(board(false))
            #expect(marked.frame.height / marked.unit > plain.frame.height / plain.unit)
            #expect(marked.frame.maxY + marked.legs < room.foot)
        }
    }
}
