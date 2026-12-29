import SwiftUI

/// Where everything on a large scale's dial goes. The hand stands straight up at the weight now, and the dial turns
/// less for each pound when an earlier weight or a goal is far off, so both always show.
struct ScaleDialShape {
    let size: CGSize
    let reading: ScaleDial.Reading?

    struct Tick: Equatable {
        let angle: Angle
        /// On a long one; nil on a short one.
        let value: Double?
        let isLong: Bool
    }

    /// What the dial takes over the ground: its face, its ring, and a flag standing on it.
    static func height(hasGoal: Bool) -> CGFloat { radius + ring - sunk + (hasGoal ? 30 : 0) + Space.s2 }

    static let radius: CGFloat = 152
    static let ring: CGFloat = 9
    /// How far its middle is under the ground's edge.
    static let sunk: CGFloat = 8
    /// The furthest an earlier weight or a goal gets from the top, in degrees.
    static let reach = 58.0
    /// The degrees one pound or kilogram turns the hand.
    private static let most = 5.3
    private static let steps: [Double] = [1, 2, 5, 10, 20, 50]

    var center: CGPoint { CGPoint(x: size.width / 2, y: size.height + Self.sunk) }

    private var middle: Double { reading?.now ?? 0 }

    var turn: Double {
        let furthest = [reading?.from, reading?.goal].compactMap { $0.map { abs($0 - middle) } }.max() ?? 0
        return min(Self.most, Self.reach / max(furthest, 0.001))
    }

    /// 0 points to the trailing side, and -90 straight up.
    func angle(_ value: Double) -> Angle { .degrees((value - middle) * turn - 90) }

    /// The ticks over the ground, every fifth one long. An unused scale has its ticks and no numbers.
    var ticks: [Tick] {
        guard reading != nil else {
            return (1..<36).map { .init(angle: .degrees(Double($0) * 5 - 180), value: nil, isLong: $0 % 6 == 0) }
        }
        let step = Self.steps.first { $0 * turn >= 4.8 } ?? 100
        let edge = 86 / turn
        let first = max(0, Int(((middle - edge) / step).rounded(.up)))
        let last = max(first, Int(((middle + edge) / step).rounded(.down)))
        return (first...last).map { place in
            let value = Double(place) * step
            let isLong = place.isMultiple(of: 5)
            // A number at the very foot of the dial would run into the ground.
            let hasNumber = isLong && abs(value - middle) * turn < 76
            return .init(angle: angle(value), value: hasNumber ? value : nil, isLong: isLong)
        }
    }

    func point(_ angle: Angle, out distance: CGFloat) -> CGPoint {
        CGPoint(x: center.x + cos(angle.radians) * distance, y: center.y + sin(angle.radians) * distance)
    }
}
