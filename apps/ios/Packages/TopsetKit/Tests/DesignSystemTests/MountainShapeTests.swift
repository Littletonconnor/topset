import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("The mountain two people climb")
struct MountainShapeTests {
    private let card = MountainClimb<Never>.shape(CGSize(width: 370, height: 150), place: .card)
    private let screen = MountainClimb<Never>.shape(CGSize(width: 402, height: 874), place: .screen(covered: 220))

    @Test("every set is a step up, and a full plan is the summit")
    func climbs() {
        for shape in [card, screen] {
            let heights = (0...52).map { shape.point(Double($0) / 52).y }
            #expect(zip(heights, heights.dropFirst()).allSatisfy { $0 > $1 })
            #expect(abs(shape.point(1).x - shape.middle) < 1)
            #expect(shape.point(1).y - shape.top < 5)
        }
    }

    @Test("the path stays on the mountain and inside the picture")
    func stays() {
        for shape in [card, screen] {
            for step in 0...100 {
                let point = shape.point(Double(step) / 100)
                #expect(abs(point.x - shape.middle) <= shape.half(point.y))
                #expect((0...shape.size.width).contains(point.x))
            }
        }
    }

    @Test("nothing past the plan climbs above the summit")
    func capped() {
        #expect(card.point(1.4) == card.point(1))
        #expect(card.point(-0.2) == card.point(0))
    }

    @Test("the foot is clear of the panel")
    func panel() {
        #expect(screen.point(0).y < 874 - 220)
    }
}
