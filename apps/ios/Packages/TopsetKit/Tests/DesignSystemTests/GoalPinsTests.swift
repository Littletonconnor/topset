import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Goal pins")
struct GoalPinsTests {
    private func pin(_ share: Double, added: Double = 0) -> GoalPins.Pin {
        .init(id: "a", name: "Back Squat", weight: "255", share: share, added: added)
    }

    @Test("a pin is full only at its goal, and never bare")
    func plates() {
        #expect(pin(1).isHit)
        #expect(!pin(0.99).isHit)
        #expect(pin(0).plates == GoalPins.Pin.start)
        #expect(pin(-1).plates == GoalPins.Pin.start)
    }

    @Test("any gain shows as gold, and never more gold than plates")
    func gold() {
        #expect(pin(0.4).added == 0)
        #expect(pin(0.4, added: 0.01).added == 1)
        #expect(pin(1, added: 5).added == GoalPins.Pin.full)
    }

    @Test("a full pin's plates stay under its star and clear of the next pin's", arguments: 1...GoalPins.most)
    func shape(count: Int) {
        let shape = GoalPinsShape(size: CGSize(width: 370, height: 164), pins: count)
        for place in 0..<GoalPins.Pin.full { #expect(shape.plate(0, place).minY >= shape.top) }
        guard count > 1 else { return }
        #expect(shape.plate(0, 0).maxX < shape.plate(1, 0).minX)
    }
}
