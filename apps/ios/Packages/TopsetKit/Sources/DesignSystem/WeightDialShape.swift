import SwiftUI

/// Where everything on a scale's dial goes. It turns so the hand and the mark
/// sit either side of the top, and a long way between them takes more to a
/// tick, so both always show.
struct WeightDialShape {
    let size: CGSize
    let now: Double
    let mark: Double
    var isSmall = false

    struct Tick: Equatable {
        let value: Double
        let isLong: Bool
    }

    /// The furthest apart the hand and the mark get, in degrees.
    static let spread = 56.0
    private static let steps: [Double] = [1, 2, 5, 10, 20, 50]

    var radius: CGFloat { size.height * 0.756 }
    /// The dial runs off the bottom of its card, and off the side of one with words.
    var center: CGPoint { CGPoint(x: size.width * (isSmall ? 0.5 : 0.68), y: size.height * 1.049) }
    /// What the ticks and the hand are measured in: 1 on a card.
    var unit: CGFloat { radius / 124 }

    private var middle: Double { (now + mark) / 2 }

    /// The degrees one pound or kilogram turns the hand.
    var turn: Double { min(12, Self.spread / max(abs(now - mark), 0.001)) }

    /// What one tick stands for.
    var step: Double { Self.steps.first { $0 * turn >= 8 } ?? 100 }

    /// 0 points to the trailing side, and -90 straight up.
    func angle(_ value: Double) -> Angle { .degrees((value - middle) * turn - 90) }

    /// The ticks over the top of the dial, every fifth one long.
    var ticks: [Tick] {
        let reach = 100 / turn
        let first = max(0, Int(((middle - reach) / step).rounded(.up)))
        let last = Int(((middle + reach) / step).rounded(.down))
        return (first...max(first, last)).map { Tick(value: Double($0) * step, isLong: $0.isMultiple(of: 5)) }
    }

    func point(_ angle: Angle, out distance: CGFloat) -> CGPoint {
        CGPoint(x: center.x + cos(angle.radians) * distance, y: center.y + sin(angle.radians) * distance)
    }

    /// A point in radii from the middle.
    func at(_ across: CGFloat, _ down: CGFloat) -> CGPoint {
        CGPoint(x: center.x + across * radius, y: center.y + down * radius)
    }
}
