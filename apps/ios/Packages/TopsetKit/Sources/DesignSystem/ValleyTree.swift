import SwiftUI

/// A pine beside the trail, one side in the plate's light.
struct ValleyTree {
    let depth: CGFloat
    let aside: CGFloat
    let size: CGFloat

    /// Furthest first, so nearer ones stand in front.
    static let planted = [
        ValleyTree(depth: 0.8, aside: 300, size: 1), ValleyTree(depth: 0.74, aside: -260, size: 1.1),
        ValleyTree(depth: 0.66, aside: 250, size: 1.2), ValleyTree(depth: 0.6, aside: -215, size: 1.3),
        ValleyTree(depth: 0.52, aside: 205, size: 1.2), ValleyTree(depth: 0.44, aside: -190, size: 1.3),
        ValleyTree(depth: 0.36, aside: 196, size: 1.2), ValleyTree(depth: 0.29, aside: -168, size: 1.2),
        ValleyTree(depth: 0.2, aside: 176, size: 1.1), ValleyTree(depth: 0.1, aside: -172, size: 1.2),
        ValleyTree(depth: 0.02, aside: 176, size: 1.2),
    ]

    private static let outline: [(CGFloat, CGFloat)] = [
        (0, -52), (14, -28), (8, -28), (18, -8), (2.5, -8), (2.5, 1), (-2.5, 1), (-2.5, -8), (-18, -8), (-8, -28),
        (-14, -28),
    ]
    private static let litSide: [(CGFloat, CGFloat)] = [(0, -52), (14, -28), (8, -28), (18, -8), (5, -8), (2, -28)]

    /// - Parameter meadow: the ground's color at the horizon, which trees far away fade into.
    func paint(on trail: TrailDepth, light: TrailLight, meadow: Color, in context: GraphicsContext) {
        let near = trail.scale(depth)
        let unit = near * size * 1.35
        let width = trail.size.width
        let foot = CGPoint(x: width / 2 + aside * (0.5 + 0.5 * near) * width / 402, y: trail.point(depth).y)
        // The plate is a little right of the middle.
        let side: CGFloat = foot.x < width * 0.6 ? 1 : -1
        let dark = light.ground.mix(with: .black, by: 0.22)
            .mix(with: meadow.mix(with: light.ground, by: 0.5), by: min(1, Double(depth) * 1.2))
        let cast = CGRect(
            x: foot.x - (side * 5 + 19) * unit, y: foot.y - 1.9 * unit, width: 38 * unit, height: 6.8 * unit)
        context.fill(Path(ellipseIn: cast), with: .color(light.shadow.opacity(0.35)))
        func shape(_ points: [(CGFloat, CGFloat)], flip: CGFloat = 1) -> Path {
            LandPainter.shape(points.map { CGPoint(x: foot.x + $0.0 * unit * flip, y: foot.y + $0.1 * unit) })
        }
        context.fill(shape(Self.outline), with: .color(dark))
        context.fill(shape(Self.litSide, flip: side), with: .color(dark.mix(with: light.edge, by: 0.55)))
    }
}
