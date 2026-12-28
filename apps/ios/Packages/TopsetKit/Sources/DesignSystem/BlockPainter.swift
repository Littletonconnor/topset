import SwiftUI

/// Draws a block to stand a cup on, with the light along its top and its near side.
struct BlockPainter {
    let front: CGRect
    let light: TrailLight

    /// How far its top shows over its front.
    static let top: CGFloat = 9

    func paint(in context: GraphicsContext) {
        let top = LandPainter.shape([
            CGPoint(x: front.minX + 7, y: front.minY - Self.top), CGPoint(x: front.maxX - 7, y: front.minY - Self.top),
            CGPoint(x: front.maxX, y: front.minY), CGPoint(x: front.minX, y: front.minY),
        ])
        context.fill(top, with: LandPainter.down(light.standTop, from: front.minY - Self.top, to: front.minY))
        context.fill(
            Path(front),
            with: .linearGradient(
                Gradient(colors: light.stand), startPoint: front.origin, endPoint: CGPoint(x: front.maxX, y: front.minY)
            ))
        LitEdge(
            from: CGPoint(x: front.minX + 1, y: front.minY), to: CGPoint(x: front.maxX - 1, y: front.minY), width: 2.2
        ).paint(light.rim, in: context)
        LitEdge(
            from: CGPoint(x: front.minX + 1, y: front.minY + 3), to: CGPoint(x: front.minX + 1, y: front.maxY - 2),
            width: 1.6, opacity: 0.5
        ).paint(light.rim, in: context)
        bolts(in: context)
    }

    /// What holds the top on: a steel bolt at each end of the front.
    private func bolts(in context: GraphicsContext) {
        for x in [front.minX + 9, front.maxX - 9] {
            let bolt = CGRect(center: CGPoint(x: x, y: front.minY + 10), radius: 2.6)
            context.fill(Path(ellipseIn: bolt.offsetBy(dx: 0, dy: 1)), with: .color(light.shadow.opacity(0.5)))
            context.fill(
                Path(ellipseIn: bolt),
                with: LandPainter.down([light.steel.bright, light.steel.dark], from: bolt.minY, to: bolt.maxY))
            context.fill(Path(ellipseIn: CGRect(center: bolt.center, radius: 1)), with: .color(light.line.opacity(0.7)))
        }
    }
}
