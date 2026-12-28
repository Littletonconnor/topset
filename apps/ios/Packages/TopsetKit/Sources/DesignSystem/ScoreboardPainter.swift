import SwiftUI

/// Draws a flip board without its cards: posts bolted to the ground, a frame
/// with a bright top edge and a screw in each corner, and a well for each card.
struct ScoreboardPainter {
    let board: ScoreboardShape
    let light: TrailLight

    private var ink: Color { light.near.shade.mix(with: light.line, by: 0.45) }

    func paint(in context: GraphicsContext) {
        let (unit, frame) = (board.unit, board.frame)
        for side in [CGFloat(-1), 1] {
            let post = CGRect(
                x: frame.midX + side * frame.width * 0.34 - 3.25 * unit, y: frame.maxY - 8 * unit, width: 6.5 * unit,
                height: board.legs + 8 * unit)
            PostPainter(ink: ink, light: light).paint(post, in: context)
        }
        let outline = Path(roundedRect: frame, cornerRadius: 16 * unit)
        var raised = context
        raised.addFilter(.shadow(color: light.shadow.opacity(0.45), radius: 5 * unit, y: 5 * unit))
        raised.fill(outline, with: .color(ink.mix(with: .black, by: 0.35)))
        let front = CGRect(x: frame.minX, y: frame.minY, width: frame.width, height: frame.height - 2.5 * unit)
        context.fill(
            Path(roundedRect: front, cornerRadius: 16 * unit),
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: ink.mix(with: .white, by: 0.2), location: 0),
                    .init(color: ink.mix(with: .white, by: 0.05), location: 0.08), .init(color: ink, location: 1),
                ]), startPoint: CGPoint(x: 0, y: front.minY), endPoint: CGPoint(x: 0, y: front.maxY)))
        for x in [front.minX, front.maxX] {
            for y in [front.minY, front.maxY] {
                let inward = CGPoint(
                    x: x + (x < front.midX ? 6 : -6) * unit, y: y + (y < front.midY ? 6 : -6) * unit)
                screw(at: inward, in: context)
            }
        }
        for index in 0..<board.count {
            let well = board.card(index).insetBy(dx: -2.5 * unit, dy: -2.5 * unit)
            context.fill(
                Path(roundedRect: well, cornerRadius: 11 * unit), with: .color(ink.mix(with: .black, by: 0.45)))
        }
    }

    private func screw(at middle: CGPoint, in context: GraphicsContext) {
        let unit = board.unit
        for (radius, color) in [(2.1, light.steel.dark), (1.7, light.steel.bright)] as [(CGFloat, Color)] {
            context.fill(
                Path(ellipseIn: CGRect(center: middle, radius: radius * unit)), with: .color(color))
        }
        var slot = Path()
        slot.move(to: CGPoint(x: middle.x - 1.1 * unit, y: middle.y - 0.6 * unit))
        slot.addLine(to: CGPoint(x: middle.x + 1.1 * unit, y: middle.y + 0.6 * unit))
        context.stroke(slot, with: .color(light.line), lineWidth: 0.6 * unit)
    }
}

/// Draws a round steel post on a foot with two bolts in it.
struct PostPainter {
    let ink: Color
    let light: TrailLight

    /// - Parameter standing: the post, from its top to the ground.
    func paint(_ standing: CGRect, in context: GraphicsContext) {
        let (x, width, ground) = (standing.midX, standing.width, standing.maxY)
        // Sunk a little into its foot, so no sky shows between them.
        let post = CGRect(x: standing.minX, y: standing.minY, width: width, height: standing.height + 2)
        context.fill(
            Path(roundedRect: post, cornerRadius: width * 0.3),
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: ink.mix(with: .white, by: 0.38), location: 0),
                    .init(color: ink.mix(with: .white, by: 0.08), location: 0.3),
                    .init(color: ink.mix(with: .black, by: 0.35), location: 1),
                ]), startPoint: CGPoint(x: post.minX, y: 0), endPoint: CGPoint(x: post.maxX, y: 0)))
        for side in [CGFloat(-1), 1] {
            let bolt = CGRect(
                x: x + side * width * 1.4 - width * 0.24, y: ground - width * 0.22, width: width * 0.48,
                height: width * 0.4)
            context.fill(Path(roundedRect: bolt, cornerRadius: width * 0.1), with: .color(light.steel.face))
        }
        let foot = CGRect(x: x - width * 2, y: ground, width: width * 4, height: width * 0.75)
        context.fill(
            Path(roundedRect: foot, cornerRadius: width * 0.3),
            with: LandPainter.down(
                [ink.mix(with: .white, by: 0.25), ink.mix(with: .black, by: 0.3)], from: foot.minY, to: foot.maxY))
    }
}
