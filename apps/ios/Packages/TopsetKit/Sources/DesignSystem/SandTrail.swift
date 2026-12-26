import SwiftUI

/// A hill with a sand path along its top edge: the ground a weight goal is
/// drawn on.
struct SandTrail {
    /// The middle of the path, from one edge of the picture to the other.
    let line: [CGPoint]
    let width: CGFloat

    func paint(on size: CGSize, light: TrailLight, sun: CGRect, in context: GraphicsContext) {
        HillPainter(size: size, light: light, sun: sun).paint(under: line, in: context)
        let path = Path { $0.addLines(line) }
        let style = { (width: CGFloat) in StrokeStyle(lineWidth: width, lineCap: .butt, lineJoin: .round) }
        context.stroke(path, with: .color(light.shadow.opacity(0.18)), style: style(width + 2))
        context.stroke(path, with: .color(light.plate.rim), style: style(width))
    }
}
