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

    @Test("dots mark only the way still to climb, and none are on the snow")
    func dots() {
        for shape in [card, screen] {
            let dots = shape.dots(from: 0.4, apart: 8)
            #expect(dots.count > 3)
            #expect(dots.allSatisfy { $0.point.y < shape.point(0.4).y })
            #expect(dots.allSatisfy { $0.point.y > shape.top + (shape.foot - shape.top) * 0.2 })
        }
    }

    @Test("tall words push the summit under them, with room for a face on it")
    func words() {
        let size = CGSize(width: 402, height: 874)
        let short = MountainClimb<Never>.shape(size, place: .screen(covered: 220, words: 160))
        let tall = MountainClimb<Never>.shape(size, place: .screen(covered: 220, words: 320))
        let full = MountainClimb<Never>.shape(size, place: .screen(covered: 520, words: 480))
        #expect(short == screen)
        #expect(tall.top - 320 >= 60)
        #expect(full.foot - full.top >= 140)
    }

    @Test("the foot is clear of the panel")
    func panel() {
        #expect(screen.point(0).y < 874 - 220)
    }
}
