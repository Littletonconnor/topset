import SwiftUI

/// A mountain, as parts of the picture's width and height.
struct Peak {
    let x: CGFloat
    let y: CGFloat
    /// How far its two sides reach.
    let left: CGFloat
    let right: CGFloat

    init(_ x: CGFloat, _ y: CGFloat, _ left: CGFloat, _ right: CGFloat) {
        self.x = x
        self.y = y
        self.left = left
        self.right = right
    }
}

/// Mountains in one pair of inks, standing on one line.
struct MountainRange {
    let peaks: [Peak]
    let inks: LitInks
    /// Where their feet are, down the picture.
    let foot: CGFloat
}

/// One mountain in the plate's light: a bright side, a dark one with a soft
/// ridge between them, and a quiet fold down each.
struct LitMountain {
    let top: CGPoint
    let foot: CGFloat
    /// How far each side reaches, in points.
    let left: CGFloat
    let right: CGFloat
    let inks: LitInks
    let light: TrailLight
    /// Where the plate is, across.
    let sun: CGFloat

    private var height: CGFloat { foot - top.y }
    /// Which way the dark side is.
    private var away: CGFloat { sun < top.x ? 1 : -1 }

    /// The ridge between its two sides, down from the top.
    private static let ridge: [(CGFloat, CGFloat)] = [
        (0, 0), (0.035, 0.13), (0.005, 0.3), (0.06, 0.5), (0.045, 0.7), (0.15, 1.03),
    ]

    func paint(in context: GraphicsContext) {
        guard height > 0 else { return }
        let (west, east) = (side(-left), side(right))
        var outline = LandCurve.path(through: west.reversed() + east.dropFirst())
        outline.closeSubpath()
        context.fill(
            outline,
            with: down([
                .init(color: inks.lit.mix(with: light.rim, by: 0.2), location: 0),
                .init(color: inks.lit, location: 0.55),
                .init(color: inks.lit.mix(with: light.haze, by: 0.34), location: 1),
            ]))
        var inside = context
        inside.clip(to: outline)
        shade(in: inside)
        folds(in: inside)
        // The edge that faces the plate catches it.
        let bright = LandCurve.path(through: Array((away > 0 ? west : east).prefix(5)))
        context.stroke(
            bright, with: fading(light.rim, 0.6, over: 0...0.5),
            style: StrokeStyle(lineWidth: max(0.7, min(1.5, height * 0.009)), lineCap: .round))
    }

    private func shade(in context: GraphicsContext) {
        let wide = (left + right) * 2
        var dark = LandCurve.path(through: Self.ridge.map(place))
        dark.addLine(to: CGPoint(x: top.x + away * wide, y: foot + 9))
        dark.addLine(to: CGPoint(x: top.x + away * wide, y: top.y - 9))
        dark.addLine(to: CGPoint(x: top.x, y: top.y - 9))
        dark.closeSubpath()
        context.fill(
            dark,
            with: down([
                .init(color: inks.shade, location: 0),
                .init(color: inks.shade.mix(with: inks.lit, by: 0.18), location: 0.6),
                .init(color: inks.shade.mix(with: light.haze, by: 0.32), location: 1),
            ]))
    }

    /// One on each side, running down the slope and fading out at its foot.
    private func folds(in context: GraphicsContext) {
        let bright = (away > 0 ? left : right) / height
        let dark = (away > 0 ? right : left) / height
        let nearDown: [(CGFloat, CGFloat)] = [
            (-0.02, 0.26), (-0.12 * bright - 0.03, 0.46), (-0.2 * bright - 0.02, 0.7), (-0.42 * bright, 1.03),
        ]
        let nearUp: [(CGFloat, CGFloat)] = [
            (-0.1 * bright, 1.03), (-0.06 * bright, 0.72), (-0.02, 0.48), (-0.02, 0.26),
        ]
        context.fill(
            LandCurve.fold(down: nearDown.map(place), up: nearUp.map(place)),
            with: fading(inks.shade, 0.34, over: 0.24...1))
        let start = 0.12 * dark + 0.02
        let farDown: [(CGFloat, CGFloat)] = [
            (start, 0.3), (0.22 * dark, 0.52), (0.36 * dark, 0.78), (0.5 * dark, 1.03),
        ]
        let farUp: [(CGFloat, CGFloat)] = [
            (0.86 * dark, 1.03), (0.6 * dark, 0.72), (0.3 * dark, 0.44), (start, 0.3),
        ]
        context.fill(
            LandCurve.fold(down: farDown.map(place), up: farUp.map(place)),
            with: fading(inks.shade.mix(with: light.line, by: 0.1), 0.4, over: 0.28...1))
    }

    /// A place on the mountain: how far toward the dark side and how far down, as parts of its height.
    private func place(_ spot: (CGFloat, CGFloat)) -> CGPoint {
        CGPoint(x: top.x + away * height * spot.0, y: top.y + height * spot.1)
    }

    /// One side from the top down, a little uneven so no two slopes are the same.
    private func side(_ reach: CGFloat) -> [CGPoint] {
        [0, 0.035, 0.12, 0.28, 0.48, 0.72, 1].map { (share: CGFloat) -> CGPoint in
            guard share > 0 else { return top }
            let uneven = 1 + 0.05 * sin(share * 6 + top.x * 0.05) * (1 - share)
            let drop = pow(share, 1.06) - (share < 0.1 ? 0.012 : 0)
            return CGPoint(x: top.x + reach * pow(share, 0.96) * uneven, y: top.y + height * drop)
        }
    }

    private func down(_ stops: [Gradient.Stop]) -> GraphicsContext.Shading {
        .linearGradient(
            Gradient(stops: stops), startPoint: CGPoint(x: 0, y: top.y), endPoint: CGPoint(x: 0, y: foot))
    }

    private func fading(_ color: Color, _ opacity: Double, over part: ClosedRange<CGFloat>) -> GraphicsContext.Shading {
        .linearGradient(
            Gradient(colors: [color.opacity(opacity), color.opacity(0)]),
            startPoint: CGPoint(x: 0, y: top.y + height * part.lowerBound),
            endPoint: CGPoint(x: 0, y: top.y + height * part.upperBound))
    }
}
