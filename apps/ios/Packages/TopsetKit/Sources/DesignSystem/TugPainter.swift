import SwiftUI

/// Draws the rope, its red ribbon, and the line on the ground with the marks everyone's feet have left.
struct TugPainter {
    let shape: TugShape
    let light: TrailLight

    /// Chalked where the ribbon started, with a tick for each step either way.
    func line(in context: GraphicsContext) {
        let (middle, ground, unit) = (shape.middle, shape.ground, shape.unit)
        for step in [-3, -2, -1, 1, 2, 3] as [CGFloat] {
            var tick = Path()
            tick.move(to: CGPoint(x: middle + step * 17 * unit, y: ground + 2 * unit))
            tick.addLine(to: CGPoint(x: middle + step * 17.8 * unit, y: ground + 8 * unit))
            context.stroke(tick, with: .color(.white.opacity(0.55)), lineWidth: 1.8 * unit)
        }
        context.fill(
            LandPainter.shape([
                CGPoint(x: middle - 3 * unit, y: ground - 9 * unit),
                CGPoint(x: middle + 3 * unit, y: ground - 9 * unit),
                CGPoint(x: middle + 5.5 * unit, y: ground + 13 * unit),
                CGPoint(x: middle - 5.5 * unit, y: ground + 13 * unit),
            ]), with: .color(.white.opacity(0.9)))
    }

    /// Scraped by both feet of everyone who has slid from where they started.
    ///
    /// - Parameter moved: how far they have, in points.
    func skids(moved: CGFloat, in context: GraphicsContext) {
        guard abs(moved) > 1 else { return }
        let unit = shape.unit
        for (side, count) in [(PartnerSide.me, shape.left), (.friend, shape.right)] {
            for index in 0..<count {
                let feet = shape.feet(side, index)
                for foot in [26, -16] as [CGFloat] {
                    let from = feet.x + side.sign * foot * unit
                    for (down, width, color) in [
                        (3, 4.4, light.line.opacity(0.4)), (5.8, 1.2, light.edge.opacity(0.4)),
                    ] as [(CGFloat, CGFloat, Color)] {
                        var skid = Path()
                        skid.move(to: CGPoint(x: from, y: feet.y + down * unit))
                        skid.addLine(to: CGPoint(x: from + moved, y: feet.y + down * unit))
                        context.stroke(
                            skid, with: .color(color), style: StrokeStyle(lineWidth: width * unit, lineCap: .round))
                    }
                }
            }
        }
    }

    /// Behind the last on each side, so they go under the lifters.
    func tails(in context: GraphicsContext) {
        for side in PartnerSide.allCases {
            RopePainter(light: light, unit: shape.unit).paint(along: RopePainter.loose(shape.tail(side)), in: context)
        }
    }

    /// - Parameter taut: 0 for a rope that hangs a little, 1 for a tight one.
    func rope(taut: Double, in context: GraphicsContext) {
        let from = shape.hands(.me, max(0, shape.left - 1))
        let to = shape.hands(.friend, max(0, shape.right - 1))
        let sag = 8 * shape.unit * (1 - taut)
        let points = (0...12).map { step -> CGPoint in
            let share = CGFloat(step) / 12
            return CGPoint(x: from.x + (to.x - from.x) * share, y: from.y + sag * sin(share * .pi))
        }
        RopePainter(light: light, unit: shape.unit).paint(along: points, in: context)
        for (side, count) in [(PartnerSide.me, shape.left), (.friend, shape.right)] {
            for index in 0..<count { fist(at: shape.hands(side, index), in: context) }
        }
        var tied = context
        tied.translateBy(x: shape.middle, y: shape.rope + sag)
        // It swings back under the rope as that tightens.
        tied.rotate(by: .radians(0.5 * (1 - taut)))
        ribbon(in: tied)
    }

    /// Hands closed over the rope, with the lines between their fingers.
    private func fist(at hands: CGPoint, in context: GraphicsContext) {
        let (unit, skin) = (shape.unit, light.lifter.body)
        for (radius, color) in [
            (6.2, light.line), (5, Color(red: skin.x, green: skin.y, blue: skin.z)),
        ] as [(CGFloat, Color)] {
            context.fill(
                Path(ellipseIn: CGRect(center: hands, radius: radius * unit)), with: .color(color))
        }
        for finger in [-2.8, -0.4, 2] as [CGFloat] {
            context.fill(
                Path(CGRect(x: hands.x + finger * unit, y: hands.y - 3 * unit, width: 0.8 * unit, height: 6 * unit)),
                with: .color(light.line.opacity(0.6)))
        }
    }

    /// Tied round the start of `context`.
    private func ribbon(in context: GraphicsContext) {
        let unit = shape.unit
        let red = PlateColor.red.fill
        let (bright, deep) = (red.mix(with: .white, by: 0.28), red.mix(with: light.shadow, by: 0.3))
        let ends: [(CGFloat, CGFloat)] = [(-3.6, 2), (3.6, 2), (7.5, 33), (1, 27), (-5.5, 34)]
        context.fill(
            LandPainter.shape(ends.map { CGPoint(x: $0.0 * unit, y: $0.1 * unit) }),
            with: .linearGradient(
                Gradient(colors: [bright, red, deep, red]), startPoint: CGPoint(x: -6 * unit, y: 0),
                endPoint: CGPoint(x: 7 * unit, y: 0)))
        let knot = CGRect(x: -5 * unit, y: -5.4 * unit, width: 10 * unit, height: 10.8 * unit)
        context.fill(
            Path(roundedRect: knot, cornerRadius: 2.4 * unit),
            with: LandPainter.down([bright, deep], from: knot.minY, to: knot.maxY))
        for fold in [-2, 1] as [CGFloat] {
            context.fill(
                Path(CGRect(x: knot.minX, y: fold * unit, width: knot.width, height: 0.8 * unit)),
                with: .color(light.line.opacity(0.35)))
        }
    }
}
