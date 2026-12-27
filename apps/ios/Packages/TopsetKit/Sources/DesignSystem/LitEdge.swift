import SwiftUI

/// A thin line of light where an edge faces the plate in the sky.
struct LitEdge {
    let from: CGPoint
    let to: CGPoint
    let width: CGFloat
    var opacity: Double = 1

    func paint(_ color: Color, in context: GraphicsContext) {
        let line = Path { path in
            path.move(to: from)
            path.addLine(to: to)
        }
        context.stroke(
            line, with: .color(color.opacity(opacity)), style: StrokeStyle(lineWidth: width, lineCap: .round))
    }
}
