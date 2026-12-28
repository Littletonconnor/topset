import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Hanging from one bar")
struct BarHangShapeTests {
    /// A tile, a card under its words, and a phone screen with a short and a tall panel.
    private let rooms = [
        PictureRoom(CGSize(width: 224, height: 212), place: .underWords(height: 138)),
        PictureRoom(CGSize(width: 370, height: 192), place: .underWords(height: 120)),
        PictureRoom(CGSize(width: 402, height: 874), place: .screen(covered: 130, words: 170)),
        PictureRoom(CGSize(width: 375, height: 667), place: .screen(covered: 330, words: 160)),
    ]

    @Test("everyone hangs between the posts, off the ground, with a pin over them", arguments: 1...4)
    func hangers(count: Int) {
        for room in rooms {
            let shape = BarHangShape(room: room, count: count)
            #expect(shape.bar - 7 * shape.unit - PinOutline.height(face: shape.faceSize) >= room.top)
            #expect(shape.ground < room.foot && shape.horizon < shape.ground)
            #expect(shape.size.width / 2 + shape.half < shape.size.width)
            for index in 0..<count {
                let lifter = shape.lifter(index)
                #expect(abs(lifter.figure - shape.figure) < 0.5, "the hands stay on the bar")
                #expect(lifter.ground < shape.ground && !lifter.ground.isNaN)
                #expect(abs(shape.across(index) - shape.size.width / 2) < shape.half)
            }
        }
    }

    @Test("the bar dips most in the middle and not at all at the posts")
    func dip() {
        let shape = BarHangShape(room: rooms[0], count: 2)
        let middle = shape.size.width / 2
        #expect(shape.dip(at: middle) > shape.dip(at: middle + shape.half / 2))
        #expect(shape.dip(at: middle + shape.half) == 0)
    }
}
