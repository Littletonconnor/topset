import SwiftUI

/// What stands on the ground casts this under it: soft, and gone at its edge.
struct GroundShadow {
    let middle: CGPoint
    /// How far it reaches to either side.
    let reach: CGFloat
    let light: TrailLight

    func paint(in context: GraphicsContext) {
        var ground = context
        ground.translateBy(x: middle.x, y: middle.y)
        ground.scaleBy(x: 1, y: 0.085)
        ground.fill(
            Path(ellipseIn: CGRect(x: -reach, y: -reach, width: reach * 2, height: reach * 2)),
            with: .radialGradient(
                Gradient(stops: [
                    .init(color: light.shadow.opacity(0.7), location: 0),
                    .init(color: light.shadow.opacity(0.42), location: 0.55),
                    .init(color: light.shadow.opacity(0), location: 1),
                ]), center: .zero, startRadius: 0, endRadius: reach))
    }
}
