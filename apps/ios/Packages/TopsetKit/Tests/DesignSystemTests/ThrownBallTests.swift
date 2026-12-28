import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("A ball on its way")
struct ThrownBallTests {
    private let shapes = [(358, 90), (358, 150), (240, 170)].map {
        BallPassShape(size: CGSize(width: $0.0, height: $0.1))
    }

    @Test("dots follow the ball, and there are none while it is held")
    func trail() {
        for shape in shapes {
            #expect(ThrownBall.trail(shape.ball, thrown: 0).isEmpty)
            let dots = ThrownBall.trail(shape.ball, thrown: 1)
            #expect(dots.first == shape.ball(thrown: 0))
            let edge = shape.ball(thrown: 1).x - BallPassShape.ball / 2 * shape.unit
            #expect(dots.allSatisfy { $0.x < edge })
        }
    }
}
