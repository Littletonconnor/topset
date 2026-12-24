import SwiftUI

/// The mountain people climb: smooth slopes with long folds down them, the
/// plate's light on one side, and snow that follows the folds.
struct SlopePainter {
    let shape: MountainShape
    let light: TrailLight
    let sun: CGRect

    private typealias Spots = [(CGFloat, CGFloat)]

    private var tall: CGFloat { shape.foot - shape.top }

    private static let ridge: Spots = [
        (0, 0), (0.022, 0.1), (0.006, 0.22), (0.05, 0.38), (0.035, 0.55), (0.1, 0.76), (0.09, 1.04),
    ]
    private static let hem: Spots = [
        (-0.5, 0.2), (-0.13, 0.155), (-0.085, 0.2), (-0.05, 0.13), (-0.012, 0.185), (0.03, 0.125), (0.07, 0.195),
        (0.105, 0.14), (0.5, 0.19),
    ]

    func paint(in context: GraphicsContext) {
        let (left, right) = (shape.side(-1), shape.side(1))
        let size = shape.size
        var outline = LandCurve.path(through: left.reversed() + right.dropFirst())
        outline.addLine(to: CGPoint(x: size.width + 20, y: size.height + 20))
        outline.addLine(to: CGPoint(x: -20, y: size.height + 20))
        outline.closeSubpath()
        context.fill(
            outline,
            with: down(
                [
                    light.near.lit.mix(with: light.rim, by: 0.16),
                    light.near.lit.mix(with: light.near.shade, by: 0.3),
                    light.near.shade.mix(with: light.ground, by: 0.45),
                ], from: 0))
        var inside = context
        inside.clip(to: outline)
        let dark = light.near.shade.mix(with: light.shadow, by: 0.45)
        inside.fill(shaded(Self.ridge), with: down([dark.opacity(0.55), dark.opacity(0.34)], from: 0))
        folds(dark: dark, in: inside)
        LandPainter(size: size, light: light, sun: sun).sunlight(
            .init(
                center: CGPoint(x: sun.midX + sun.width * 0.15, y: sun.midY), radius: size.width * 0.55,
                opacity: light.strength * 0.85), in: inside)
        snow(in: inside)
        // The edge that faces the plate.
        context.stroke(
            LandCurve.path(through: Array(left.prefix(7))),
            with: .linearGradient(
                Gradient(colors: [light.rim.opacity(0.8), light.rim.opacity(0)]),
                startPoint: CGPoint(x: 0, y: shape.top), endPoint: CGPoint(x: 0, y: shape.top + tall * 0.75)),
            lineWidth: tall > 240 ? 1.8 : 1.1)
    }

    /// Long and soft, each from high on the slope to the foot, where it is gone.
    private func folds(dark: Color, in context: GraphicsContext) {
        let bright = light.near.lit.mix(with: light.edge, by: 0.45)
        let folds = [
            Fold(
                down: [(-0.05, 0.17), (-0.13, 0.36), (-0.2, 0.62), (-0.36, 1.04)],
                up: [(-0.12, 1.04), (-0.1, 0.66), (-0.07, 0.4), (-0.05, 0.17)], color: dark, opacity: 0.3),
            Fold(
                down: [(-0.17, 0.34), (-0.3, 0.58), (-0.5, 1.04)],
                up: [(-0.42, 1.04), (-0.27, 0.66), (-0.17, 0.34)], color: bright, opacity: 0.4),
            Fold(
                down: [(0.1, 0.2), (0.2, 0.42), (0.3, 0.7), (0.36, 1.04)],
                up: [(0.58, 1.04), (0.42, 0.66), (0.25, 0.4), (0.1, 0.2)], color: dark, opacity: 0.42),
            Fold(
                down: [(0.04, 0.4), (0.12, 0.6), (0.17, 1.04)], up: [(0.3, 1.04), (0.18, 0.66), (0.04, 0.4)],
                color: bright, opacity: 0.16),
        ]
        for fold in folds {
            context.fill(
                LandCurve.fold(down: fold.down.map(place), up: fold.up.map(place)),
                with: down([fold.color.opacity(fold.opacity), fold.color.opacity(0)], from: fold.down[0].1))
        }
    }

    private struct Fold {
        let down: Spots
        let up: Spots
        let color: Color
        let opacity: Double
    }

    private func snow(in context: GraphicsContext) {
        var cap = LandCurve.path(through: Self.hem.map(place))
        cap.addLine(to: CGPoint(x: shape.size.width + 20, y: shape.top - 20))
        cap.addLine(to: CGPoint(x: -20, y: shape.top - 20))
        cap.closeSubpath()
        let white = Color.white.mix(with: light.near.lit, by: light == .day ? 0 : 0.13)
        context.fill(cap, with: .color(white))
        var snow = context
        snow.clip(to: cap)
        snow.fill(shaded(Array(Self.ridge.prefix(4))), with: .color(white.mix(with: light.far.shade, by: 0.34)))
    }

    /// Everything past a ridge, on the side away from the plate.
    private func shaded(_ ridge: Spots) -> Path {
        var path = LandCurve.path(through: ridge.map(place))
        path.addLine(to: CGPoint(x: shape.size.width + 20, y: path.currentPoint?.y ?? shape.foot))
        path.addLine(to: CGPoint(x: shape.size.width + 20, y: shape.top - 9))
        path.closeSubpath()
        return path
    }

    /// A place on the mountain, from the summit: across as part of the picture's width, down as part of the climb.
    private func place(_ spot: (CGFloat, CGFloat)) -> CGPoint {
        CGPoint(x: shape.middle + shape.size.width * spot.0, y: shape.top + tall * spot.1)
    }

    private func down(_ colors: [Color], from top: CGFloat) -> GraphicsContext.Shading {
        LandPainter.down(colors, from: shape.top + tall * top, to: shape.foot)
    }
}
