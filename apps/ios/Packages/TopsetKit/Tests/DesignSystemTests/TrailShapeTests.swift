import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("The trail from the side")
struct TrailShapeTests {
    private let size = CGSize(width: 370, height: 112)

    @Test("whoever is furthest still has trail ahead, however far that is", arguments: [0, 1500, 14_800, 160_000])
    func ahead(metres: Double) {
        let shape = TrailShape(size: size, furthest: metres)
        #expect(shape.across(metres) < size.width * 0.8)
        #expect(shape.across(0) == 26)
    }

    @Test("the path stays inside the picture", arguments: stride(from: 0, through: 370, by: 10).map { CGFloat($0) })
    func inside(across: CGFloat) {
        let height = TrailShape(size: size, furthest: 5000).path(at: across)
        #expect(height > size.height * 0.5 && height < size.height)
    }

    @Test("a relay's flag is on the card")
    func flag() {
        let trail = TrailShape(size: CGSize(width: 370, height: 112), furthest: 4000, faceSize: 30, finish: 9000)
        #expect(trail.across(9000) < 340 && trail.across(4000) < trail.across(9000))
    }
}
