import SwiftUI

/// Draws the hills, and the path over them on its own, so it can grow while they stay still.
struct TrailPainter {
    let shape: TrailShape
    let light: TrailLight
    /// How far the lifter has been; the land doesn't need it.
    var mine: Double?
    let way: TrailWay

    private var width: CGFloat { shape.size.width }

    private static let mountains = [Peak(0.1, 0.52, 0.5, 0.5), Peak(0.4, 0.5, 0.5, 0.55), Peak(1.02, 0.5, 0.5, 0.5)]

    func land(in context: GraphicsContext) {
        let painter = LandPainter(size: shape.size, light: light, sun: shape.sun)
        painter.sky(in: context)
        painter.mountains(.init(peaks: Self.mountains, inks: light.far, foot: shape.size.height), in: context)
        painter.haze(
            foot: shape.size.height * 0.95, height: shape.size.height * 0.5, opacity: 0.55, in: context)
        let hill = stride(from: -4, through: width + 8, by: 4).map { CGPoint(x: $0, y: shape.path(at: $0)) }
        HillPainter(size: shape.size, light: light, sun: shape.sun, hasFolds: true).paint(under: hill, in: context)
        painter.grain(in: context)
    }

    func road(in context: GraphicsContext) {
        path(in: context)
        marks(in: context)
    }

    /// Solid as far as anyone has been, dotted beyond, with the lifter's own stretch in blue.
    private func path(in context: GraphicsContext) {
        let furthest = shape.furthest > 0 ? shape.across(shape.furthest) : -6
        let ahead = StrokeStyle(lineWidth: 3.2, lineCap: .round, dash: [0.1, 8.4])
        context.stroke(
            line(from: furthest + 7, to: way.dotsEnd(past: shape.furthest).map(shape.across) ?? width + 10),
            with: .color(.white), style: ahead)
        guard shape.furthest > 0 else { return }
        let round = { (line: CGFloat) in StrokeStyle(lineWidth: line, lineCap: .round, lineJoin: .round) }
        var raised = context
        raised.addFilter(.shadow(color: light.shadow.opacity(0.42), radius: 2, y: 2))
        raised.stroke(line(from: -6, to: furthest), with: .color(.white), style: round(6.6))
        guard let mine, mine > way.mineFrom else { return }
        let start = way.mineFrom > 0 ? shape.across(way.mineFrom) : -6
        context.stroke(line(from: start, to: shape.across(mine)), with: .color(Palette.accent), style: round(3.5))
    }

    private func marks(in context: GraphicsContext) {
        func point(_ metres: Double) -> CGPoint {
            let across = shape.across(metres)
            return CGPoint(x: across, y: shape.path(at: across))
        }
        for place in way.plates(upTo: shape.furthest) {
            WayMark(light: light).paint(at: point(place), radius: 4.4, flat: 1, in: context)
        }
        for mark in way.marks { WayMark(light: light).paint(at: point(mark), radius: 6, flat: 1, in: context) }
        if let finish = way.finish { FlagPainter(height: 30, light: light).paint(at: point(finish), in: context) }
    }

    private func line(from start: CGFloat, to end: CGFloat) -> Path {
        LandPainter.along(from: start, to: end) { shape.path(at: $0) }
    }
}

/// The path as far as anyone has got, growing under them as they set off.
struct StripRoad: View, Animatable {
    let shape: TrailShape
    let light: TrailLight
    let way: TrailWay
    var furthest: Double
    /// How far the lifter has been; -1 for nobody's trail of their own.
    var mine: Double

    var animatableData: AnimatablePair<Double, Double> {
        get { .init(furthest, mine) }
        set { (furthest, mine) = (newValue.first, newValue.second) }
    }

    var body: some View {
        var now = shape
        now.furthest = max(0, furthest)
        // Laid out for the end of the way, not for where the path has got to.
        now.most = max(shape.most ?? 0, shape.furthest)
        return Canvas { context, _ in
            TrailPainter(shape: now, light: light, mine: mine < 0 ? nil : mine, way: way).road(in: context)
        }
    }
}
