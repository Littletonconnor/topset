import SwiftUI

/// Draws the rack and one bar on it.
struct RaisedBarPainter {
    let shape: RaisedBarShape
    let light: TrailLight

    func rack(in context: GraphicsContext) {
        let (size, unit, floor) = (shape.room.size, shape.unit, shape.floor)
        let ink = RackInks(light)
        // The gym's floor, over the front of the land.
        let mat: [Color] =
            light == .day
            ? [TrailLight.color(0xC9D3D6), TrailLight.color(0x8FA0A6)]
            : [light.line.mix(with: light.rim, by: 0.26), light.line.mix(with: .black, by: 0.25)]
        context.fill(
            Path(CGRect(x: 0, y: floor, width: size.width, height: size.height - floor)),
            with: LandPainter.down(mat, from: floor, to: size.height))
        context.fill(
            Path(CGRect(x: 0, y: floor - 2 * unit, width: size.width, height: 3 * unit)), with: .color(light.line))
        for x in [shape.middle - shape.half, shape.middle + shape.half] { upright(at: x, ink, in: context) }
        box(
            CGRect(
                x: shape.middle - shape.half - 7 * unit, y: shape.crown - 2 * unit, width: (shape.half + 7 * unit) * 2,
                height: 11 * unit), 4 * unit, ink.post, in: context)
    }

    func upright(at x: CGFloat, _ ink: RackInks, in context: GraphicsContext) {
        let unit = shape.unit
        let post = CGRect(
            x: x - 7 * unit, y: shape.crown, width: 14 * unit, height: shape.floor - shape.crown + 4 * unit)
        context.fill(
            Path(roundedRect: post, cornerRadius: 3 * unit),
            with: .linearGradient(
                Gradient(colors: [
                    ink.post.mix(with: .white, by: 0.22), ink.post, ink.post.mix(with: .black, by: 0.3),
                ]), startPoint: CGPoint(x: post.minX, y: 0), endPoint: CGPoint(x: post.maxX, y: 0)))
        for hole in shape.holes {
            context.fill(
                Path(ellipseIn: CGRect(center: CGPoint(x: x, y: hole.height), radius: 3.1 * unit)),
                with: .color(ink.post.mix(with: .black, by: 0.4)))
            context.fill(
                Path(
                    ellipseIn: CGRect(
                        center: CGPoint(x: x + 0.4 * unit, y: hole.height + 0.6 * unit), radius: 2.2 * unit)),
                with: .color(.white.opacity(hole.isWhole ? 0.95 : 0.5)))
        }
        box(
            CGRect(x: x - 22 * unit, y: shape.floor + unit, width: 44 * unit, height: 7 * unit), 3 * unit, ink.post,
            in: context)
    }

    /// Every hole up to a gain, in the lifter's blue.
    func passed(to gain: Double, in context: GraphicsContext) {
        guard gain > 0 else { return }
        for hole in shape.holes where hole.height >= shape.height(gain) - 0.5 {
            for x in [shape.middle - shape.half, shape.middle + shape.half] {
                context.fill(
                    Path(ellipseIn: CGRect(center: CGPoint(x: x, y: hole.height), radius: 2.6 * shape.unit)),
                    with: .color(TrailLight.color(0x4AA8FF)))
            }
        }
    }

    /// A bar across the middle of `size`, on its two hooks.
    ///
    /// - Parameters:
    ///   - color: its plates'; nil for an empty bar, whose sleeves show.
    ///   - whip: how far its ends hang below its middle, in points.
    func bar(_ color: PlateColor?, whip: CGFloat, in size: CGSize, _ context: GraphicsContext) {
        let (unit, middle) = (shape.unit, CGPoint(x: size.width / 2, y: size.height / 2))
        for side in [CGFloat(-1), 1] { hook(at: middle.x + side * shape.half, side: side, y: middle.y, in: context) }
        let down = { (x: CGFloat) -> CGFloat in
            let out = (x - middle.x) / max(shape.reach, 1)
            return middle.y + whip * out * out
        }
        RodPainter(light: light, width: 5.6 * unit).paint(
            across: middle.x - shape.reach + 2...middle.x + shape.reach - 2,
            grip: middle.x - 62 * unit...middle.x + 62 * unit, line: down, in: context)
        guard let color else { return sleeves(at: middle, in: context) }
        // From the end in: how far, half its height, and how thick.
        let plates: [(from: CGFloat, half: CGFloat, thick: CGFloat)] = [(11.5, 21, 8), (22, 31, 11), (34, 31, 11)]
        for side in [CGFloat(-1), 1] {
            for plate in plates {
                let x = middle.x + side * (shape.reach - plate.from * unit)
                disc(
                    CGRect(
                        x: x - plate.thick * unit / 2, y: down(x) - plate.half * unit, width: plate.thick * unit,
                        height: plate.half * 2 * unit), color.fill, in: context)
            }
            let collar = middle.x + side * (shape.reach - 5 * unit)
            box(
                CGRect(x: collar - 2.2 * unit, y: down(collar) - 6 * unit, width: 4.4 * unit, height: 12 * unit),
                1.5 * unit, light.line, in: context)
        }
    }

    /// The thick ends plates go on, each with the collar they rest against.
    private func sleeves(at middle: CGPoint, in context: GraphicsContext) {
        let (unit, steel) = (shape.unit, light.steel)
        for side in [CGFloat(-1), 1] {
            let (end, collar) = (middle.x + side * shape.reach, middle.x + side * (shape.reach - 50 * unit))
            let sleeve = CGRect(
                x: min(end, collar), y: middle.y - 5 * unit, width: abs(end - collar), height: 10 * unit)
            let stop = CGRect(x: collar - 2.5 * unit, y: middle.y - 9 * unit, width: 5 * unit, height: 18 * unit)
            for (rect, radius) in [(sleeve, 3 * unit), (stop, 2 * unit)] {
                context.fill(
                    Path(roundedRect: rect.insetBy(dx: -0.8 * unit, dy: -0.8 * unit), cornerRadius: radius + 0.8),
                    with: .color(light.line.opacity(0.8)))
                context.fill(
                    Path(roundedRect: rect, cornerRadius: radius),
                    with: LandPainter.down([steel.bright, steel.face], from: rect.minY, to: rect.maxY))
            }
        }
    }

    /// Yellow, with a lip that keeps the bar on it.
    private func hook(at x: CGFloat, side: CGFloat, y: CGFloat, in context: GraphicsContext) {
        let (unit, yellow) = (shape.unit, PlateColor.yellow.fill)
        box(
            CGRect(x: x - 10 * unit, y: y + 1.6 * unit, width: 20 * unit, height: 7 * unit), 2.4 * unit,
            yellow.mix(with: .black, by: 0.5), in: context)
        let arm = CGRect(x: x - 10 * unit, y: y + unit, width: 20 * unit, height: 5.6 * unit)
        context.fill(
            Path(roundedRect: arm, cornerRadius: 2.4 * unit),
            with: LandPainter.down(
                [yellow.mix(with: .white, by: 0.45), yellow.mix(with: .black, by: 0.1)], from: arm.minY, to: arm.maxY))
        box(
            CGRect(x: x + (side > 0 ? 6 : -10) * unit, y: y - 7 * unit, width: 4 * unit, height: 13 * unit),
            1.6 * unit, yellow, in: context)
    }

    /// A plate from the side, lit from above, with its lip bright on one side and dark on the other.
    private func disc(_ rect: CGRect, _ color: Color, in context: GraphicsContext) {
        let unit = shape.unit
        let outline = Path(roundedRect: rect, cornerRadius: 3.4 * unit)
        context.fill(
            Path(roundedRect: rect.insetBy(dx: -0.8 * unit, dy: -0.8 * unit), cornerRadius: 4 * unit),
            with: .color(light.line.opacity(0.8)))
        context.fill(
            outline,
            with: LandPainter.down(
                [color.mix(with: .white, by: 0.4), color, color.mix(with: .black, by: 0.35)], from: rect.minY,
                to: rect.maxY))
        for (share, edge) in [(0.24, Color.white.opacity(0.4)), (0.7, .black.opacity(0.28))] as [(CGFloat, Color)] {
            context.fill(
                Path(
                    CGRect(
                        x: rect.minX + rect.width * share, y: rect.minY + 3.5 * unit, width: 1.2 * unit,
                        height: rect.height - 7 * unit)), with: .color(edge))
        }
    }

    private func box(_ rect: CGRect, _ radius: CGFloat, _ color: Color, in context: GraphicsContext) {
        context.fill(Path(roundedRect: rect, cornerRadius: radius), with: .color(color))
    }
}
