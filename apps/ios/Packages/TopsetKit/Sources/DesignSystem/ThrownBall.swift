import SwiftUI

/// The medicine ball part of the way through its throw: it spins as it
/// flies, with its dotted path behind it and its shadow on the ground, smaller the higher it is.
struct ThrownBall: View, Animatable {
    /// The ball's middle, from 0 in the thrower's hands to 1.
    let path: (Double) -> CGPoint
    let light: TrailLight
    /// One of the picture's own points.
    let unit: CGFloat
    let ground: CGFloat
    var thrown: Double

    var animatableData: Double {
        get { thrown }
        set { thrown = newValue }
    }

    /// Once round on its way, so it is lit from the same side when it lands.
    private static let spin = 360.0

    /// The dots behind the ball, ending short of it.
    static func trail(_ path: (Double) -> CGPoint, thrown: Double) -> [CGPoint] {
        stride(from: 0, through: thrown - 0.27, by: 0.1).map(path)
    }

    var body: some View {
        let ball = path(thrown)
        let high = min(1, max(0, (ground - ball.y) / (120 * unit)))
        ForEach(Array(Self.trail(path, thrown: thrown).enumerated()), id: \.offset) { _, dot in
            Circle().fill(.white).frame(width: 2.8 * unit, height: 2.8 * unit).position(dot)
        }
        Ellipse()
            .fill(light.shadow.opacity(thrown > 0 ? 0.55 - 0.3 * high : 0))
            .frame(width: (26 - 8 * high) * unit, height: (5.2 - 1.6 * high) * unit)
            .position(x: ball.x, y: ground + 2 * unit)
        light.pass("ball")
            .resizable()
            .frame(width: BallPassShape.ball * unit, height: BallPassShape.ball * unit)
            .rotationEffect(.degrees(thrown * Self.spin))
            .position(ball)
    }
}
