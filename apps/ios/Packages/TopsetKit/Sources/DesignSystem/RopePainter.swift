import SwiftUI

/// Draws a twisted rope along a line of points: a dark edge, hemp lit along
/// its top and the strands wound round it.
struct RopePainter {
    let light: TrailLight
    /// The rope is a little over five of these thick.
    let unit: CGFloat

    private static let hemp = TrailLight.color(0xD9BE86)
    private static let lit = TrailLight.color(0xF7E7C2)
    private static let strand = TrailLight.color(0x7A5624)

    func paint(along points: [CGPoint], in context: GraphicsContext) {
        guard points.count > 1 else { return }
        var line = Path()
        line.addLines(points)
        let style = { (width: CGFloat) in StrokeStyle(lineWidth: width * unit, lineJoin: .round) }
        var raised = context
        raised.addFilter(.shadow(color: light.shadow.opacity(0.4), radius: 2, y: 2))
        raised.stroke(line, with: .color(light.line), style: style(7))
        context.stroke(line, with: .color(Self.hemp), style: style(5.4))
        context.stroke(line, with: .color(Self.lit), style: style(1.8))
        context.stroke(twist(along: points), with: .color(Self.strand.opacity(0.8)), lineWidth: 1.1 * unit)
    }

    /// The same points with their corners rounded, as a loose rope lies.
    static func loose(_ points: [CGPoint]) -> [CGPoint] {
        guard points.count > 2, let first = points.first, let last = points.last else { return points }
        let middles = zip(points, points.dropFirst()).map { CGPoint(x: ($0.x + $1.x) / 2, y: ($0.y + $1.y) / 2) }
        let bends = zip(middles, middles.dropFirst()).enumerated().flatMap { index, ends in
            let corner = points[index + 1]
            return (0...6).map { step -> CGPoint in
                let (there, back) = (CGFloat(step) / 6, 1 - CGFloat(step) / 6)
                let along = { (from: CGFloat, over: CGFloat, to: CGFloat) in
                    back * back * from + 2 * back * there * over + there * there * to
                }
                return CGPoint(x: along(ends.0.x, corner.x, ends.1.x), y: along(ends.0.y, corner.y, ends.1.y))
            }
        }
        return [first] + bends + [last]
    }

    /// A slanted stroke across the rope every few points.
    private func twist(along points: [CGPoint]) -> Path {
        let (every, half) = (4.6 * unit, 2.6 * unit)
        var path = Path()
        var left = every / 2
        for (from, to) in zip(points, points.dropFirst()) {
            let (dx, dy) = (to.x - from.x, to.y - from.y)
            let long = (dx * dx + dy * dy).squareRoot()
            guard long > 0, every > 0 else { continue }
            let (x, y) = (dx / long, dy / long)
            while left <= long {
                let middle = CGPoint(x: from.x + x * left, y: from.y + y * left)
                path.move(to: CGPoint(x: middle.x - (x * 0.8 - y) * half, y: middle.y - (y * 0.8 + x) * half))
                path.addLine(to: CGPoint(x: middle.x + (x * 0.8 - y) * half, y: middle.y + (y * 0.8 + x) * half))
                left += every
            }
            left -= long
        }
        return path
    }
}
