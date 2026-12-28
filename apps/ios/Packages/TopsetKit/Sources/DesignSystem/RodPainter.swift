import SwiftUI

/// Draws a steel bar that can bend: a dark edge, steel lit from above and the
/// crosshatched grip where hands go.
struct RodPainter {
    let light: TrailLight
    let width: CGFloat

    /// - Parameters:
    ///   - across: from one end to the other.
    ///   - grip: the part with a crosshatch.
    ///   - line: how far down the bar is at a place across.
    func paint(
        across: ClosedRange<CGFloat>, grip: ClosedRange<CGFloat>, line: (CGFloat) -> CGFloat,
        in context: GraphicsContext
    ) {
        let step = max(1, (across.upperBound - across.lowerBound) / 32)
        let places = Array(stride(from: across.lowerBound, through: across.upperBound, by: step))
        let steel = light.steel
        for (share, lift, color) in [
            (1.2, 0, light.line), (1, 0, steel.dark), (0.62, 0.1, steel.face.mix(with: steel.bright, by: 0.5)),
            (0.22, 0.27, .white.opacity(0.9)),
        ] as [(CGFloat, CGFloat, Color)] {
            var path = Path()
            path.addLines(places.map { CGPoint(x: $0, y: line($0) - lift * width) })
            context.stroke(
                path, with: .color(color), style: StrokeStyle(lineWidth: width * share, lineCap: .round))
        }
        var hatch = Path()
        for x in stride(from: grip.lowerBound, through: grip.upperBound, by: max(1.6, width * 0.38)) {
            hatch.addRect(CGRect(x: x, y: line(x) - width * 0.38, width: width * 0.1, height: width * 0.76))
        }
        context.fill(hatch, with: .color(light.line.opacity(0.35)))
    }
}
