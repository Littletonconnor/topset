import SwiftUI

/// A pool round a swimmer: the same land through the window, the far edge under
/// it, a lane rope, and the water, which goes over the swimmer once they are drawn.
struct PoolPainter {
    let layout: LiftSceneLayout
    let light: TrailLight

    private var width: CGFloat { layout.size.width }
    private var height: CGFloat { layout.size.height }
    /// The pool's far edge, under the window.
    private var edge: CGFloat { layout.ground - layout.figure * 0.3 }
    /// The water's surface where the swimmer is.
    private var surface: CGFloat { layout.ground - layout.figure * 0.13 }

    private var water: Color {
        TrailLight.color(0x1F8FB5).mix(with: light.line, by: light == .day ? 0.05 : light == .dusk ? 0.35 : 0.6)
    }

    /// The window, the edge and the lane behind the swimmer.
    func paint(in context: GraphicsContext) {
        let deck = CGRect(x: 0, y: edge - 7, width: width, height: 7)
        context.fill(Path(deck), with: .color(light.line.mix(with: light.rim, by: light == .day ? 0.75 : 0.4)))
        context.fill(
            Path(CGRect(x: 0, y: edge, width: width, height: height - edge)),
            with: LandPainter.down([water.mix(with: light.rim, by: 0.22), water], from: edge, to: height))
        for bar in layout.windowBars {
            context.fill(
                Path(CGRect(x: width * bar, y: 0, width: 3.4, height: edge - 7)),
                with: .color(light == .day ? light.ground : light.line))
        }
        // The rope between lanes: floats, a gap apart.
        var rope = Path()
        rope.move(to: CGPoint(x: 0, y: edge + layout.figure * 0.06))
        rope.addLine(to: CGPoint(x: width, y: edge + layout.figure * 0.06))
        context.stroke(
            rope, with: .color(light.rim.opacity(0.75)),
            style: StrokeStyle(lineWidth: 2.6, lineCap: .round, dash: [6, 6]))
    }

    /// The water in front, with the light of the hour on it.
    func paintWater(in context: GraphicsContext) {
        let wave = { (x: CGFloat) in surface + 1.6 * sin(x / 13) }
        context.fill(
            LandPainter.below(layout.size, wave),
            with: LandPainter.down(
                [
                    water.mix(with: light.rim, by: 0.12).opacity(0.78),
                    water.mix(with: light.line, by: 0.25).opacity(0.9),
                ],
                from: surface, to: height))
        context.stroke(
            LandPainter.along(from: -4, to: width + 4, wave), with: .color(light.rim.opacity(0.7)), lineWidth: 1.4)
        for (row, share) in [(0.35, 0.5), (0.7, 0.34)] as [(CGFloat, CGFloat)] {
            let y = surface + (height - surface) * row
            let from = width * layout.across - width * share / 2
            context.stroke(
                LandPainter.along(from: from, to: from + width * share) { y + 1.2 * sin($0 / 9) },
                with: .color(light.rim.opacity(0.28)), lineWidth: 2)
        }
    }
}
