import SwiftUI

/// Smooth lines through a few points, so a ridge needs eight numbers, not a hundred.
enum LandCurve {
    /// A line that passes through every point without a corner.
    static func path(through points: [CGPoint]) -> Path {
        Path { path in
            guard let first = points.first else { return }
            path.move(to: first)
            add(points, to: &path)
        }
    }

    /// Goes on through `points`, from the first of them.
    static func add(_ points: [CGPoint], to path: inout Path) {
        for index in points.indices.dropLast() {
            let (from, end) = (points[index], points[index + 1])
            let before = points[max(index - 1, 0)]
            let after = points[min(index + 2, points.count - 1)]
            path.addCurve(
                to: end,
                control1: CGPoint(x: from.x + (end.x - before.x) / 6, y: from.y + (end.y - before.y) / 6),
                control2: CGPoint(x: end.x - (after.x - from.x) / 6, y: end.y - (after.y - from.y) / 6))
        }
    }

    /// A long fold of land: down one curve and back up the other.
    static func fold(down: [CGPoint], up: [CGPoint]) -> Path {
        var outline = path(through: down)
        if let foot = up.first { outline.addLine(to: foot) }
        add(up, to: &outline)
        outline.closeSubpath()
        return outline
    }
}
