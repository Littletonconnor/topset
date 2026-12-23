import SwiftUI

/// Draws the sky, the far mountains, the weeks' own land and the path over it.
struct ClimbPainter {
    let shape: ClimbShape
    let light: TrailLight
    /// How far along the path is walked, the first week being 0; nil before it starts.
    let reached: Double?
    /// A flag on the last week: the end of a block. The plate rises behind it as the weeks go by.
    var flagged = true

    private var size: CGSize { shape.size }
    private var last: Double { Double(shape.weeks.count - 1) }

    private static let mountains = [
        Peak(0.05, 0.5, 0.35, 0.4), Peak(0.36, 0.62, 0.4, 0.4), Peak(0.64, 0.56, 0.35, 0.4),
    ]

    /// Low enough for two lines of words over it, whatever the week.
    private var sun: CGRect {
        let risen = flagged ? CGFloat(min(max((reached ?? 0) / max(last, 1), 0), 1)) : 0.8
        let radius = size.height * 0.28
        return CGRect(
            x: size.width * 0.8 - radius, y: size.height * (0.7 - 0.12 * risen) - radius, width: radius * 2,
            height: radius * 2)
    }

    func paint(in context: GraphicsContext) {
        let painter = LandPainter(size: size, light: light, sun: sun)
        painter.sky(in: context)
        painter.mountains(.init(peaks: Self.mountains, inks: light.far, foot: size.height, seed: 8), in: context)
        let ridge = shape.ridge(from: shape.ends.lowerBound, to: shape.ends.upperBound)
        RockPainter(size: size, light: light, sun: sun.midX).paint(under: ridge, in: context)
        path(in: context)
        painter.grain(in: context)
    }

    private func path(in context: GraphicsContext) {
        let start = reached ?? shape.ends.lowerBound
        if start < last {
            var ahead = Path()
            ahead.addLines(shape.ridge(from: start, to: last))
            context.stroke(
                ahead, with: .color(.white), style: StrokeStyle(lineWidth: 2.6, lineCap: .round, dash: [0.1, 6.4]))
        }
        if let reached {
            var walked = Path()
            walked.addLines(shape.ridge(from: shape.ends.lowerBound, to: min(reached, last)))
            context.stroke(walked, with: .color(.white), style: StrokeStyle(lineWidth: 4.4, lineCap: .round))
        }
        if flagged { flag(at: shape.point(last), in: context) }
        for week in shape.weeks.indices {
            mark(at: shape.point(Double(week)), done: reached.map { Double(week) <= $0 } ?? false, in: context)
        }
    }

    /// A week behind the lifter is a small plate; one ahead is an open ring.
    private func mark(at point: CGPoint, done: Bool, in context: GraphicsContext) {
        func disc(_ radius: CGFloat, down: CGFloat = 0) -> Path {
            Path(
                ellipseIn: CGRect(
                    x: point.x - radius, y: point.y + down - radius, width: radius * 2, height: radius * 2))
        }
        // More weeks than fit at full size draw smaller.
        let unit = min(1, shape.column / 18)
        guard done else {
            context.fill(disc(5 * unit), with: .color(light.near.shade))
            context.stroke(disc(5 * unit), with: .color(.white), lineWidth: 2 * unit)
            return
        }
        context.fill(disc(6.4 * unit, down: 1.4), with: .color(light.shadow.opacity(0.35)))
        context.fill(disc(6.4 * unit), with: .color(.white))
        context.stroke(
            disc(4.1 * unit), with: .color(.white.mix(with: light.near.shade, by: 0.35)), lineWidth: 0.9 * unit)
        context.fill(disc(1.7 * unit), with: .color(light.near.shade))
    }

    /// Taller once the lifter is on the last week, so it flies over their face.
    private func flag(at foot: CGPoint, in context: GraphicsContext) {
        let arrived = (reached ?? 0) >= last && (reached ?? 0) < last + 1
        let top = foot.y - (arrived ? 76 : 44)
        context.fill(
            Path(ellipseIn: CGRect(x: foot.x - 6, y: foot.y - 1, width: 12, height: 3.6)),
            with: .color(light.shadow.opacity(0.45)))
        // Toward the block, so it is never cut off by the picture's edge.
        let cloth = Self.cloth(at: CGPoint(x: foot.x, y: top))
        context.fill(cloth, with: .color(Palette.plateYellow))
        var fold = context
        fold.clip(to: cloth)
        fold.fill(
            Path(CGRect(x: foot.x - 9, y: top - 4, width: 10, height: 30)), with: .color(light.shadow.opacity(0.18)))
        var pole = Path()
        pole.move(to: foot)
        pole.addLine(to: CGPoint(x: foot.x, y: top))
        context.stroke(pole, with: .color(.white), style: StrokeStyle(lineWidth: 2.8, lineCap: .round))
        context.fill(
            Path(ellipseIn: CGRect(x: foot.x - 2.9, y: top - 3.9, width: 5.8, height: 5.8)), with: .color(.white))
    }

    private static func cloth(at top: CGPoint) -> Path {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: top.x + x, y: top.y + y) }
        return Path { path in
            path.move(to: point(-1, 3))
            path.addCurve(to: point(-25, 3.5), control1: point(-8, 0), control2: point(-13, 7))
            path.addLine(to: point(-19.5, 11.5))
            path.addLine(to: point(-25, 19))
            path.addCurve(to: point(-1, 19), control1: point(-13, 22), control2: point(-8, 16))
            path.closeSubpath()
        }
    }
}

/// The rock under a path: dark at its foot, with planes hung from the top
/// that catch the plate's light.
struct RockPainter {
    let size: CGSize
    let light: TrailLight
    /// Where the plate is, across.
    let sun: CGFloat
    var planes = 8

    func paint(under line: [CGPoint], in context: GraphicsContext) {
        guard let first = line.first, let end = line.last else { return }
        let height = size.height
        let land = LandPainter.shape(
            [CGPoint(x: first.x, y: height + 4)] + line + [CGPoint(x: end.x, y: height + 4)])
        context.fill(
            land, with: down([light.near.shade.mix(with: light.near.lit, by: 0.12), light.ground], from: 0.45))
        var rock = context
        rock.clip(to: land)
        let lit = down([light.near.lit, light.near.lit.opacity(0)], from: 0.5)
        var rough = Rough(seed: 31)
        for index in 0..<planes {
            let across = (CGFloat(index) + 0.15 + rough.next() * 0.5) / CGFloat(planes) * size.width
            let top = Self.height(of: line, at: across)
            let deep = (height - top) * (0.75 + rough.next() * 0.3)
            let wide = size.width / CGFloat(planes) * (0.55 + rough.next() * 0.3) * (sun < across ? -1 : 1)
            let far = Self.height(of: line, at: across + wide)
            rock.fill(
                LandPainter.shape([
                    CGPoint(x: across, y: top), CGPoint(x: across + wide, y: far),
                    CGPoint(x: across + wide * 1.5, y: far + deep * 0.55),
                    CGPoint(x: across + wide * 0.62, y: top + deep),
                    CGPoint(x: across + wide * 0.18, y: top + deep * 0.62),
                    CGPoint(x: across + wide * 0.42, y: top + deep * 0.36),
                    CGPoint(x: across - wide * 0.04, y: top + deep * 0.18),
                ]), with: lit)
        }
        var edge = Path()
        edge.addLines(line)
        context.stroke(edge, with: .color(light.edge.opacity(0.8)), lineWidth: 1.2)
    }

    private func down(_ colors: [Color], from top: CGFloat) -> GraphicsContext.Shading {
        .linearGradient(
            Gradient(colors: colors), startPoint: CGPoint(x: 0, y: size.height * top),
            endPoint: CGPoint(x: 0, y: size.height - 24))
    }

    /// The line's height at a place across, between the two points either side of it.
    static func height(of line: [CGPoint], at across: CGFloat) -> CGFloat {
        guard let after = line.firstIndex(where: { $0.x >= across }) else { return line.last?.y ?? 0 }
        guard after > 0 else { return line[after].y }
        let (one, other) = (line[after - 1], line[after])
        return one.y + (other.y - one.y) * (across - one.x) / max(other.x - one.x, 0.001)
    }
}
