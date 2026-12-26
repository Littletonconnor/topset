import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("The trail from the side")
struct TrailShapeTests {
    private let size = CGSize(width: 370, height: 112)
    private var room: PictureRoom { PictureRoom(size, place: .card) }

    @Test("whoever is furthest still has trail ahead, however far that is", arguments: [0, 1500, 14_800, 160_000])
    func ahead(metres: Double) {
        let shape = TrailShape(room: room, furthest: metres)
        #expect(shape.across(metres) < size.width * 0.8)
        #expect(shape.across(0) == 26)
    }

    @Test("the path stays inside the picture", arguments: stride(from: 0, through: 370, by: 10).map { CGFloat($0) })
    func inside(across: CGFloat) {
        let height = TrailShape(room: room, furthest: 5000).path(at: across)
        #expect(height > size.height * 0.5 && height < size.height)
    }

    @Test("under a card's words, every pin and the plate stay below them", arguments: [58, 110])
    func underWords(words: CGFloat) {
        let card = CGSize(width: 370, height: words + 104)
        let shape = TrailShape(
            room: PictureRoom(card, place: .underWords(height: 104)), furthest: 5000, faceSize: 30)
        #expect(shape.sun.minY > words)
        for across in stride(from: CGFloat(0), through: 370, by: 10) {
            #expect(shape.path(at: across) - PinOutline.height(face: 30) > words)
            #expect(shape.path(at: across) < card.height)
        }
    }

    @Test("a relay's flag is on the card")
    func flag() {
        let trail = TrailShape(room: room, furthest: 4000, faceSize: 30, finish: 9000)
        #expect(trail.across(9000) < 340 && trail.across(4000) < trail.across(9000))
    }
}
