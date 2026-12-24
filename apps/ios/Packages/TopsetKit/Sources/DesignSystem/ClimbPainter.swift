import SwiftUI

/// Draws the sky, the far mountains, the weeks' own land and the path over it.
struct ClimbPainter {
    let shape: ClimbShape
    let light: TrailLight
    /// How far along the path is walked, the first week being 0; nil before it starts.
    let reached: Double?

    private var size: CGSize { shape.size }
    private var last: Double { Double(shape.weeks.count - 1) }

    private static let mountains = [
        Peak(0.05, 0.5, 0.35, 0.4), Peak(0.36, 0.62, 0.4, 0.4), Peak(0.64, 0.56, 0.35, 0.4),
    ]

    /// Low enough for two lines of words over it, whatever the week.
    private var sun: CGRect {
        let radius = size.height * 0.28
        return CGRect(
            x: size.width * 0.8 - radius, y: size.height * 0.604 - radius, width: radius * 2,
            height: radius * 2)
    }

    func paint(in context: GraphicsContext) {
        let painter = LandPainter(size: size, light: light, sun: sun)
        painter.sky(in: context)
        painter.mountains(.init(peaks: Self.mountains, inks: light.far, foot: size.height), in: context)
        painter.haze(foot: size.height * 0.86, height: size.height * 0.4, opacity: 0.45, in: context)
        let ridge = shape.ridge(from: shape.ends.lowerBound, to: shape.ends.upperBound)
        HillPainter(size: size, light: light, sun: sun).paint(under: ridge, in: context)
        path(in: context)
        painter.grain(in: context)
    }

    private func path(in context: GraphicsContext) {
        let start = reached ?? shape.ends.lowerBound
        if start < last {
            var ahead = Path()
            ahead.addLines(shape.ridge(from: start, to: last))
            context.stroke(
                ahead, with: .color(.white), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [0.1, 6.4]))
        }
        if let reached {
            var walked = Path()
            walked.addLines(shape.ridge(from: shape.ends.lowerBound, to: min(reached, last)))
            var raised = context
            raised.addFilter(.shadow(color: light.shadow.opacity(0.45), radius: 2, y: 2))
            raised.stroke(
                walked, with: .color(.white), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
        }
        for week in shape.weeks.indices {
            mark(at: shape.point(Double(week)), done: reached.map { Double(week) <= $0 } ?? false, in: context)
        }
    }

    /// A week behind the lifter is a white dot with a dark middle; one ahead is an open ring.
    private func mark(at point: CGPoint, done: Bool, in context: GraphicsContext) {
        func disc(_ radius: CGFloat) -> Path {
            Path(
                ellipseIn: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
        }
        // More weeks than fit at full size draw smaller.
        let unit = min(1, shape.column / 18)
        guard done else {
            context.fill(disc(5 * unit), with: .color(light.near.shade))
            context.stroke(disc(5 * unit), with: .color(.white), lineWidth: 2 * unit)
            return
        }
        context.fill(disc(4.8 * unit), with: .color(.white))
        context.fill(disc(2.3 * unit), with: .color(light.near.shade.mix(with: light.ground, by: 0.3)))
    }
}
