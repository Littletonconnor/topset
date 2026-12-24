import SwiftUI

/// Draws the sky, the land behind, the mountain with its snow, the path up it and the flag on top.
struct MountainPainter {
    let shape: MountainShape
    let light: TrailLight
    /// How far up the path is walked by anyone, and by the lifter.
    let lead: Double
    let mine: Double?

    private static let behind = [Peak(0.04, 0.5, 0.5, 0.45), Peak(0.9, 0.44, 0.5, 0.5), Peak(0.36, 0.62, 0.4, 0.4)]

    /// Whether the mountain fills a screen rather than a card.
    private var isTall: Bool { shape.foot - shape.top > 240 }

    /// The plate in the sky, left of the summit, so the left side is the bright one.
    static func sun(over shape: MountainShape) -> CGRect {
        let radius = min(shape.size.width * 0.13, (shape.foot - shape.top) * 0.2)
        return CGRect(
            x: shape.size.width * 0.17 - radius, y: shape.top + radius * 0.5, width: radius * 2, height: radius * 2)
    }

    func paint(in context: GraphicsContext) {
        let backdrop = CGSize(width: shape.size.width, height: shape.foot)
        let painter = LandPainter(size: backdrop, light: light, sun: Self.sun(over: shape))
        painter.sky(in: context)
        painter.mountains(.init(peaks: Self.behind, inks: light.far, foot: shape.foot, seed: 17), in: context)
        rock(in: context)
        snow(in: context)
        path(in: context)
        flag(in: context)
        LandPainter(size: shape.size, light: light, sun: .zero).grain(in: context)
    }

    private func rock(in context: GraphicsContext) {
        let (left, right) = (shape.side(-1), shape.side(1))
        let below = [CGPoint(x: shape.size.width + 8, y: shape.size.height), CGPoint(x: -8, y: shape.size.height)]
        let down = GraphicsContext.Shading.linearGradient(
            Gradient(colors: [light.near.lit, light.near.shade.mix(with: light.ground, by: 0.35)]),
            startPoint: CGPoint(x: 0, y: shape.top), endPoint: CGPoint(x: 0, y: shape.foot))
        context.fill(LandPainter.shape(left.reversed() + right + below), with: down)
        // The side away from the plate.
        let ridge = (0...20).map { step -> CGPoint in
            let turn = CGFloat(step)
            let height = shape.top + (shape.foot - shape.top) * turn / 20
            let jag = shape.half(height) * 0.16 * sin(turn * 1.3)
            return CGPoint(x: shape.middle + jag + (shape.foot - shape.top) * 0.0009 * turn * turn, y: height)
        }
        context.fill(LandPainter.shape(ridge + right.reversed()), with: .color(light.shadow.opacity(0.16)))
        // The ground a panel stands on.
        let ground = CGRect(
            x: 0, y: shape.foot, width: shape.size.width, height: max(0, shape.size.height - shape.foot))
        context.fill(Path(ground), with: .color(light.near.shade.mix(with: light.ground, by: 0.35)))
    }

    private func snow(in context: GraphicsContext) {
        let (left, right) = (Array(shape.side(-1).prefix(7)), Array(shape.side(1).prefix(7)))
        guard let from = right.last, let to = left.last else { return }
        let tooth = (shape.foot - shape.top) * 0.022
        let hem = (0...8).map { step -> CGPoint in
            let across = from.x + (to.x - from.x) * CGFloat(step) / 8
            return CGPoint(x: across, y: from.y + (step.isMultiple(of: 2) ? -tooth : tooth))
        }
        context.fill(LandPainter.shape(left.reversed() + right + hem), with: .color(.white.opacity(0.9)))
    }

    /// Faint to the top, white as far as anyone has climbed, with the lifter's own stretch in blue.
    private func path(in context: GraphicsContext) {
        let wide: CGFloat = isTall ? 12 : 4.4
        context.fill(shape.ribbon(from: 0, to: 0.985, half: wide * 0.55), with: .color(.white.opacity(0.42)))
        guard lead > 0 else { return }
        let walked = shape.ribbon(from: 0, to: lead, half: wide * 0.8)
        context.fill(walked.offsetBy(dx: 0, dy: wide * 0.18), with: .color(light.shadow.opacity(0.3)))
        context.fill(walked, with: .color(.white))
        guard let mine, mine > 0 else { return }
        context.fill(shape.ribbon(from: 0, to: mine, half: wide * 0.4), with: .color(Palette.accent))
    }

    private func flag(in context: GraphicsContext) {
        let tall: CGFloat = isTall ? 30 : 16
        let foot = CGPoint(x: shape.middle, y: shape.top + 2)
        var pole = Path()
        pole.move(to: foot)
        pole.addLine(to: CGPoint(x: foot.x, y: foot.y - tall))
        context.stroke(pole, with: .color(.white), style: StrokeStyle(lineWidth: tall * 0.1, lineCap: .round))
        let (left, top) = (foot.x + 1, foot.y - tall)
        let cloth = [
            CGPoint(x: left, y: top), CGPoint(x: left + tall * 0.6, y: top),
            CGPoint(x: left + tall * 0.45, y: top + tall * 0.2), CGPoint(x: left + tall * 0.6, y: top + tall * 0.4),
            CGPoint(x: left, y: top + tall * 0.4),
        ]
        context.fill(LandPainter.shape(cloth), with: .color(PlateColor.red.fill))
    }
}
