import CoreGraphics
import SwiftUI
import Testing

@testable import DesignSystem

@MainActor
@Suite("A scale's dial")
struct WeightDialShapeTests {
    private func shape(_ now: Double, from mark: Double) -> WeightDialShape {
        WeightDialShape(size: WeightDial.size, now: now, mark: mark)
    }

    @Test("the hand turns clockwise as weight goes up, and sits as far from the top as the mark")
    func hand() {
        let shape = shape(182.4, from: 184.4)
        #expect(shape.angle(182.4) < shape.angle(184.4))
        #expect(abs(shape.angle(182.4).degrees + shape.angle(184.4).degrees + 180) < 0.001)
        #expect(abs(shape.angle(184.4).degrees - shape.angle(182.4).degrees - 24) < 0.001)
    }

    @Test("a big change still shows whole, on ticks far enough apart to read", arguments: [0.5, 4, 12, 40, 150])
    func spread(change: Double) {
        let shape = shape(180, from: 180 + change)
        #expect(shape.angle(180 + change).degrees - shape.angle(180).degrees <= WeightDialShape.spread + 0.001)
        #expect(shape.step * shape.turn >= 8)
        #expect(shape.ticks.count < 30 && shape.ticks.contains { $0.isLong })
        #expect(shape.ticks.allSatisfy { $0.value >= 0 })
    }
}
