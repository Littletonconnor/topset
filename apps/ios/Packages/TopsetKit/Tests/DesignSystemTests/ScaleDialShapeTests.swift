import SwiftUI
import Testing

@testable import DesignSystem

@Suite("A large scale's dial")
struct ScaleDialShapeTests {
    private func shape(_ reading: ScaleDial.Reading?) -> ScaleDialShape {
        ScaleDialShape(size: CGSize(width: 393, height: 180), reading: reading)
    }

    @Test("the hand stands straight up, and an earlier weight or a goal always shows", arguments: [1.0, 12, 60])
    func reach(away: Double) {
        let shape = shape(.init(now: 182, from: 182 + away / 2, goal: 182 - away))
        #expect(shape.angle(182).degrees == -90)
        #expect(shape.angle(182 - away).degrees >= -90 - ScaleDialShape.reach - 0.001)
        #expect(shape.ticks.count < 45)
        #expect(shape.ticks.contains { $0.value != nil })
    }

    @Test("every fifth pound has its number, and none run into the ground")
    func numbers() {
        #expect(shape(.init(now: 182.4)).ticks.compactMap(\.value) == [170, 175, 180, 185, 190, 195])
    }

    @Test("an unused scale has no numbers")
    func unused() {
        #expect(shape(nil).ticks.allSatisfy { $0.value == nil })
        #expect(ScaleDialShape.height(hasGoal: true) > ScaleDialShape.height(hasGoal: false))
    }
}
