import SwiftUI

/// Draws the sky with its plate, the far mountains, and a block's weeks as
/// stacks of plates standing on the ground.
struct StackPainter {
    let shape: StackShape
    /// The workouts finished in each week.
    let done: [Int]
    let easy: Set<Int>
    /// The block hasn't started: every plate to come shows faintly.
    let isAhead: Bool
    let light: TrailLight

    private var size: CGSize { shape.size }

    private static let mountains = [
        Peak(0.05, 0.56, 0.35, 0.4), Peak(0.36, 0.66, 0.4, 0.4), Peak(0.98, 0.56, 0.35, 0.4),
    ]
    /// A finished workout, lit from the left: the blue that marks the lifter's own everywhere.
    private static let plate = [0x5FB2FF, 0x1E86FF, 0x0F5FCB].map { TrailLight.color($0) }

    /// Rises as the block fills, and stays under the words.
    private var sun: CGRect {
        let all = CGFloat(max(shape.weeks * shape.planned, 1))
        let filled = min(CGFloat(done.reduce(0, +)) / all, 1)
        let radius = size.height * 0.28
        return CGRect(
            x: size.width * 0.76 - radius, y: size.height * (0.66 - 0.08 * filled) - radius, width: radius * 2,
            height: radius * 2)
    }

    func paint(in context: GraphicsContext) {
        let painter = LandPainter(size: size, light: light, sun: sun)
        painter.sky(in: context)
        painter.mountains(.init(peaks: Self.mountains, inks: light.far, foot: shape.ground + 4, seed: 8), in: context)
        ground(in: context)
        for week in 1...max(done.count, 1) { stack(week, in: context) }
        painter.grain(in: context)
    }

    private func ground(in context: GraphicsContext) {
        let line = { (x: CGFloat) in shape.ground + 1.5 * sin(x / max(size.width, 1) * 6) }
        context.fill(LandPainter.below(size, line), with: .color(light.ground))
        context.stroke(
            LandPainter.along(from: -4, to: size.width + 4, line), with: .color(light.edge), lineWidth: 1.6)
    }

    private func stack(_ week: Int, in context: GraphicsContext) {
        let middle = shape.across(week)
        let count = min(done.indices.contains(week - 1) ? done[week - 1] : 0, shape.planned)
        let isFull = count >= shape.planned
        let wide = shape.plate.width
        context.fill(
            Path(ellipseIn: CGRect(x: middle - wide * 0.56, y: shape.ground, width: wide * 1.12, height: 5.2)),
            with: .color(light.shadow.opacity(0.45)))
        context.fill(
            Path(
                roundedRect: CGRect(x: middle - wide * 0.36, y: shape.ground - 3, width: wide * 0.72, height: 4),
                cornerRadius: 2), with: .color(light.line))
        // A pin holding all its plates catches the light.
        let pin = isFull ? light.rim : light.line.mix(with: light.rim, by: 0.25)
        context.fill(
            Path(
                roundedRect: CGRect(x: middle - 1.8, y: shape.top, width: 3.6, height: shape.ground - shape.top),
                cornerRadius: 1.8), with: .color(pin))
        for place in 0..<(isAhead ? shape.planned : count) {
            plate(shape.plate(week: week, place: place, easy: easy.contains(week)), in: context)
        }
    }

    /// A plate on its side: lit along its top edge, with the groove its rim leaves.
    private func plate(_ rect: CGRect, in context: GraphicsContext) {
        let outline = Path(roundedRect: rect, cornerRadius: min(5.5, rect.height * 0.36))
        guard !isAhead else {
            context.fill(outline, with: .color(light.rim.opacity(0.45)))
            return
        }
        context.fill(
            outline,
            with: .linearGradient(
                Gradient(colors: Self.plate), startPoint: CGPoint(x: rect.minX, y: rect.midY),
                endPoint: CGPoint(x: rect.maxX, y: rect.midY)))
        guard rect.height > 5 else { return }
        context.fill(
            Path(CGRect(x: rect.minX + rect.width * 0.1, y: rect.midY - 0.6, width: rect.width * 0.8, height: 1.2)),
            with: .color(light.shadow.opacity(0.3)))
        context.fill(
            Path(
                roundedRect: CGRect(x: rect.minX + 3, y: rect.minY + 0.8, width: max(rect.width - 6, 0), height: 1.1),
                cornerRadius: 0.5), with: .color(.white.opacity(0.55)))
    }
}
