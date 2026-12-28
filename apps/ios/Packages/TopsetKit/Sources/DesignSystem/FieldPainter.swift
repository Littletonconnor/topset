import SwiftUI

/// Open land from your feet to the hills, for anything that happens on level
/// ground: the sky with its plate, mountains to each side, and soft folds
/// coming toward you, each a little brighter along its top.
struct FieldPainter {
    let size: CGSize
    let light: TrailLight
    /// Where the ground meets the sky.
    let horizon: CGFloat
    /// The plate in the sky.
    let sun: CGRect
    /// Drawn on the plate, behind the mountains.
    var onPlate: ((GraphicsContext) -> Void)?

    /// Across, and how tall as a part of `reach`; the middle stays open for the plate.
    private static let far: [(x: CGFloat, height: CGFloat)] = [
        (0.02, 0.38), (0.98, 0.36), (0.26, 0.22), (0.78, 0.21),
    ]
    private static let near: [(x: CGFloat, height: CGFloat)] = [(0.09, 0.16), (0.92, 0.17)]

    private var reach: CGFloat { min(horizon, size.width * 0.62) }

    func paint(in context: GraphicsContext) {
        let painter = LandPainter(size: size, light: light, sun: sun)
        painter.sky(depth: horizon * 1.1, in: context)
        onPlate?(context)
        for peak in Self.far { mountain(peak, wide: 0.5, inks: light.far, in: context) }
        painter.haze(foot: horizon + 4, height: reach * 0.3, opacity: 0.35, in: context)
        for peak in Self.near { mountain(peak, wide: 0.4, inks: light.near, in: context) }
        ground(in: context)
        var front = context
        front.clip(to: Path(CGRect(x: 0, y: horizon + 1, width: size.width, height: size.height)))
        painter.sunlight(
            .init(
                center: CGPoint(x: sun.midX, y: horizon), radius: size.width * 0.62, opacity: light.strength * 1.2,
                flat: 0.55), in: front)
    }

    private func mountain(
        _ peak: (x: CGFloat, height: CGFloat), wide: CGFloat, inks: LitInks, in context: GraphicsContext
    ) {
        LitMountain(
            top: CGPoint(x: peak.x * size.width, y: horizon - peak.height * reach), foot: horizon + 8,
            left: reach * wide, right: reach * wide, inks: inks, light: light, sun: sun.midX
        )
        .paint(in: context)
    }

    private func ground(in context: GraphicsContext) {
        let meadow = light.near.lit.mix(with: light.edge, by: 0.3)
        let deep = size.height - horizon
        for (index, depth) in [0, 0.12, 0.32, 0.6].enumerated() {
            let place = CGFloat(index)
            let top = horizon + deep * depth
            let line = { (x: CGFloat) -> CGFloat in
                top + (1 + place * deep * 0.014) * sin(x / max(size.width, 1) * (4.6 - place * 0.35) + place * 2.3)
            }
            let color = meadow.mix(with: light.deepGround, by: Double(index) / 3.4)
            context.fill(
                LandPainter.below(size, line),
                with: LandPainter.down(
                    [color.mix(with: light.edge, by: 0.24), color.mix(with: light.edge, by: 0.05), color], from: top,
                    to: top + deep * (0.14 + 0.12 * place)))
        }
    }
}
