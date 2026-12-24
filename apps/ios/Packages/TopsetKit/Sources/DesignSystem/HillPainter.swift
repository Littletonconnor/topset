import SwiftUI

/// The hill under a path: bright along its top, dark at its foot, with the
/// plate's light on the slope in front of it.
struct HillPainter {
    let size: CGSize
    let light: TrailLight
    let sun: CGRect
    /// Two soft folds across it, for a hill with nothing else on it.
    var hasFolds = false

    func paint(under line: [CGPoint], in context: GraphicsContext) {
        guard let first = line.first, let end = line.last, let top = line.map(\.y).min() else { return }
        let floor = size.height + 4
        let hill = LandPainter.shape([CGPoint(x: first.x, y: floor)] + line + [CGPoint(x: end.x, y: floor)])
        context.fill(
            hill,
            with: LandPainter.down(
                [
                    light.near.lit.mix(with: light.edge, by: 0.13),
                    light.near.lit.mix(with: light.near.shade, by: 0.65),
                    hasFolds ? light.ground : light.deepGround,
                ], from: top, to: size.height - (hasFolds ? 0 : 30)))
        var inside = context
        inside.clip(to: hill)
        LandPainter(size: size, light: light, sun: sun).sunlight(
            .init(
                center: CGPoint(x: sun.midX, y: sun.midY + size.height * 0.08), radius: size.height * 0.75,
                opacity: light.strength), in: inside)
        guard hasFolds else { return }
        for (height, turn, opacity) in [(0.86, 3, 0.28), (0.95, 4.4, 0.5)] as [(CGFloat, CGFloat, Double)] {
            let edge = LandPainter.below(size) { across in
                size.height * (height - 0.05 * sin(across / max(size.width, 1) * 4.4 + turn))
            }
            inside.fill(
                edge,
                with: LandPainter.down(
                    [light.deepGround.opacity(opacity), light.deepGround.opacity(opacity * 0.7)],
                    from: size.height * (height - 0.05), to: size.height))
        }
    }
}
