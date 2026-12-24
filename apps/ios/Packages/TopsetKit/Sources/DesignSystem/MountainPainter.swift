import SwiftUI

/// Draws the sky, the land behind, the mountain, the path up it and the flag on top.
struct MountainPainter {
    let shape: MountainShape
    let light: TrailLight
    /// How far up the path is walked by anyone, and by the lifter.
    let lead: Double
    let mine: Double?

    private static let behind = [Peak(0, 0.5, 0.5, 0.45), Peak(0.97, 0.44, 0.5, 0.5)]
    /// Where the path comes into the picture, below its first step.
    private static let entry = -0.16

    private var tall: CGFloat { shape.foot - shape.top }
    /// Whether the mountain fills a screen rather than a card.
    private var fillsScreen: Bool { tall > 240 }

    /// The plate in the sky, left of the summit, so the left side is the bright one.
    static func sun(over shape: MountainShape) -> CGRect {
        let radius = min(shape.size.width * 0.13, (shape.foot - shape.top) * 0.2)
        return CGRect(
            x: shape.size.width * 0.17 - radius, y: shape.top + radius * 0.5, width: radius * 2, height: radius * 2)
    }

    func paint(in context: GraphicsContext) {
        let backdrop = CGSize(width: shape.size.width, height: shape.foot)
        let sun = Self.sun(over: shape)
        let painter = LandPainter(size: backdrop, light: light, sun: sun)
        painter.sky(in: context)
        painter.mountains(.init(peaks: Self.behind, inks: light.far, foot: shape.foot), in: context)
        painter.haze(foot: shape.foot, height: tall * 0.8, opacity: 0.6, in: context)
        SlopePainter(shape: shape, light: light, sun: sun).paint(in: context)
        path(in: context)
        flag(in: context)
        LandPainter(size: shape.size, light: light, sun: .zero).grain(in: context)
    }

    /// White as far as anyone has climbed, with the lifter's own stretch in blue, and dots for what is left.
    private func path(in context: GraphicsContext) {
        let wide: CGFloat = fillsScreen ? 11.5 : 4.6
        for spot in shape.dots(from: lead, apart: wide * 1.5) {
            let radius = wide * 0.3 * spot.scale + 0.6
            let dot = CGRect(
                x: spot.point.x - radius, y: spot.point.y - radius, width: radius * 2, height: radius * 2)
            context.fill(Path(ellipseIn: dot), with: .color(.white.opacity(0.95)))
        }
        var raised = context
        raised.addFilter(
            .shadow(color: light.shadow.opacity(0.4), radius: fillsScreen ? 3 : 1.5, y: fillsScreen ? 3 : 1.4))
        raised.fill(shape.ribbon(from: Self.entry, to: lead, half: wide * 0.8), with: .color(.white))
        guard let mine, mine > 0 else { return }
        context.fill(shape.ribbon(from: Self.entry, to: mine, half: wide * 0.47), with: .color(Palette.accent))
    }

    /// Waving, in the red of a 25 kg plate.
    private func flag(in context: GraphicsContext) {
        let tall: CGFloat = fillsScreen ? 28 : 15
        var pole = Path()
        pole.move(to: CGPoint(x: shape.middle, y: shape.top + 3))
        pole.addLine(to: CGPoint(x: shape.middle, y: shape.top - tall))
        context.stroke(pole, with: .color(.white), style: StrokeStyle(lineWidth: tall * 0.085, lineCap: .round))
        let (left, top) = (shape.middle + tall * 0.04, shape.top - tall)
        func place(_ across: CGFloat, _ down: CGFloat) -> CGPoint {
            CGPoint(x: left + tall * across, y: top + tall * down)
        }
        let cloth = Path { path in
            path.move(to: place(0, 0))
            path.addCurve(to: place(0.68, 0.02), control1: place(0.25, -0.1), control2: place(0.42, 0.12))
            path.addLine(to: place(0.68, 0.42))
            path.addCurve(to: place(0, 0.42), control1: place(0.42, 0.52), control2: place(0.25, 0.3))
            path.closeSubpath()
        }
        let red = PlateColor.red.fill
        context.fill(
            cloth,
            with: .linearGradient(
                Gradient(colors: [red, red.mix(with: light.shadow, by: 0.18), red]), startPoint: place(0, 0),
                endPoint: place(0.7, 0)))
    }
}
