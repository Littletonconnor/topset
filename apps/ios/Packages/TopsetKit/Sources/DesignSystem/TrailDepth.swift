import CoreGraphics
import Foundation

/// The trail from behind you to the horizon: distance goes up the screen and
/// everything on it shrinks as it gets further away. Nothing is at the end but a flag, when there is one.
struct TrailDepth: Equatable {
    let size: CGSize
    /// Where the ground meets the sky.
    let horizon: CGFloat
    /// Where the week starts, above whatever covers the bottom of the screen.
    let foot: CGFloat
    /// The start of the path for a panel over the last `covered` points: the pins that stand on it are whole above
    /// the panel. However tall that is, they keep some ground under the sky.
    static func foot(height: CGFloat, covered: CGFloat) -> CGFloat { max(height - covered - 8, height * 0.42) }

    /// The most anyone has walked and run, in metres.
    var furthest: Double
    /// The flag; nil for a trail that goes on.
    var finish: Double?
    /// What it is laid out for while people are still on their way there; nil for where they are.
    var most: Double?

    /// The furthest person still has path ahead, and a first short walk is not at the horizon.
    /// Whoever goes past a flag leaves it behind them.
    var span: Double {
        let far = max(most ?? furthest, furthest)
        return finish.map { max($0, far) * 1.05 } ?? max(far * 1.15, 8000)
    }

    /// How far into the picture a distance is: 0 at your feet, 1 at the horizon.
    func depth(_ metres: Double) -> CGFloat { CGFloat(metres / span) * 0.86 }

    /// Where the path leaves the bottom of the picture, behind you: it never stops short of the edge.
    var edge: CGFloat { -((size.height - horizon) / max(foot - horizon, 1) - 1) / 1.6 - 0.05 }

    /// How large things are at a depth, from 1 at your feet.
    func scale(_ depth: CGFloat) -> CGFloat { 0.13 + 0.87 * pow(max(0, 1 - depth), 1.25) }

    func point(_ depth: CGFloat) -> CGPoint {
        let near = scale(depth)
        let width = size.width / 402
        let swing: CGFloat = (118 * near + 26 * (1 - near)) * sin(depth * 9.2 + 0.4)
        let drop: CGFloat = depth < 0 ? 1 - depth * 1.6 : pow(1 - min(depth, 1), 1.55)
        return CGPoint(x: size.width / 2 + (swing + depth * 22) * width, y: horizon + (foot - horizon) * drop)
    }

    /// The size of a face at a depth: it shrinks less than the path, so a person far ahead is still a person.
    func face(_ size: CGFloat, at depth: CGFloat) -> CGFloat { (size * (0.62 + 0.38 * scale(depth))).rounded() }

    /// Points along the path between two depths.
    func depths(from start: CGFloat, to end: CGFloat) -> [CGFloat] {
        guard end > start else { return [] }
        return (0...80).map { start + (end - start) * CGFloat($0) / 80 }
    }
}
