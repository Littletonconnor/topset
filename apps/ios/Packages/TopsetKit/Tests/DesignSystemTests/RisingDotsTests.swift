import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("A lift's dots under a card's words")
struct RisingDotsTests {
    private let size = CGSize(width: 361, height: 176)
    private let room = RisingDots.Room(trailing: 154)

    @Test("the dots go from the leading edge to the lifter, the best one highest")
    func places() throws {
        let dots = RisingDots.dots([270, 280, 275], in: size, room: room)
        #expect(dots.first?.x == 26)
        #expect(dots.last?.x == 207)
        #expect(dots.min { $0.y < $1.y } == dots[1])
        #expect(dots.max { $0.y < $1.y } == dots[0])
    }

    @Test("they stay under the words however tall the card grows, level when nothing moved")
    func band() {
        for height in [176.0, 320] {
            let tall = CGSize(width: 361, height: height)
            let dots = RisingDots.dots([270, 280], in: tall, room: room)
            #expect(dots.allSatisfy { $0.y > height - RisingDots.foot && $0.y < height })
        }
        let level = RisingDots.dots([270, 270, 270], in: size, room: room)
        #expect(Set(level.map(\.y)).count == 1)
        #expect(RisingDots.dots([], in: size, room: room).isEmpty)
    }

    @Test("many workouts draw smaller dots, so they don't run together")
    func radius() {
        let few = RisingDots.dots([1, 2, 3], in: size, room: room)
        let many = RisingDots.dots((1...36).map(Double.init), in: size, room: room)
        #expect(RisingDots.radius(few) > RisingDots.radius(many))
        #expect(RisingDots.radius(many) * 2 < many[1].x - many[0].x)
    }
}
