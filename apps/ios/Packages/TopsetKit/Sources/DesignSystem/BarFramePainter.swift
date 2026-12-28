import SwiftUI

/// Draws what a hang is done on: two posts with holes up them, the bar in its brackets and the hands on it.
struct BarFramePainter {
    let shape: BarHangShape
    let light: TrailLight

    private var ink: Color { light.near.shade.mix(with: light.line, by: 0.45) }

    func posts(in context: GraphicsContext) {
        let unit = shape.unit
        for side in [CGFloat(-1), 1] {
            let x = shape.size.width / 2 + side * shape.half
            let top = shape.bar - 12 * unit
            let post = CGRect(x: x - 6.5 * unit, y: top, width: 13 * unit, height: max(0, shape.ground - top))
            PostPainter(ink: ink, light: light).paint(post, in: context)
            for y in stride(from: shape.bar + 20 * unit, to: shape.ground - 24 * unit, by: 30 * unit) {
                context.fill(
                    Path(ellipseIn: CGRect(center: CGPoint(x: x, y: y), radius: 2.2 * unit)),
                    with: .color(ink.mix(with: .black, by: 0.45)))
            }
        }
    }

    /// - Parameter loaded: 0 for a straight bar, 1 for one with everyone on it, and a touch more as it settles.
    func bar(over count: Int, loaded: Double, in context: GraphicsContext) {
        let (unit, middle) = (shape.unit, shape.size.width / 2)
        let line = { (x: CGFloat) -> CGFloat in shape.bar + shape.dip(at: x) * CGFloat(loaded) }
        let grip = shape.half * 0.42
        var raised = context
        raised.addFilter(.shadow(color: light.shadow.opacity(0.5), radius: 2 * unit, y: 3 * unit))
        RodPainter(light: light, width: 8 * unit).paint(
            across: middle - shape.half - 12 * unit...middle + shape.half + 12 * unit,
            grip: middle - grip...middle + grip, line: line, in: raised)
        for side in [CGFloat(-1), 1] { bracket(at: middle + side * shape.half, in: context) }
        for index in 0..<count {
            let side = shape.lifter(index).figure
            for hand in [CGFloat(-1), 1] {
                let x = shape.across(index) + hand * side * 0.0785
                fist(at: CGPoint(x: x, y: line(x)), side: side, in: context)
            }
        }
    }

    /// Holds the bar to its post.
    private func bracket(at x: CGFloat, in context: GraphicsContext) {
        let unit = shape.unit
        let plate = CGRect(x: x - 9.5 * unit, y: shape.bar - 11 * unit, width: 19 * unit, height: 20 * unit)
        context.fill(
            Path(roundedRect: plate, cornerRadius: 4 * unit),
            with: LandPainter.down([ink.mix(with: .white, by: 0.3), light.line], from: plate.minY, to: plate.maxY))
        for (radius, color) in [(3.4, light.steel.bright), (1.5, light.line)] as [(CGFloat, Color)] {
            context.fill(
                Path(ellipseIn: CGRect(center: CGPoint(x: x, y: shape.bar - unit), radius: radius * unit)),
                with: .color(color))
        }
    }

    /// A hand closed over the bar, with the lines between its fingers.
    private func fist(at middle: CGPoint, side: CGFloat, in context: GraphicsContext) {
        let skin = light.lifter.body
        for (radius, color) in [
            (0.031, light.line), (0.0245, Color(red: skin.x, green: skin.y, blue: skin.z)),
        ] as [(CGFloat, Color)] {
            context.fill(Path(ellipseIn: CGRect(center: middle, radius: side * radius)), with: .color(color))
        }
        for finger in [-1.5, -0.5, 0.5] as [CGFloat] {
            context.fill(
                Path(
                    CGRect(
                        x: middle.x + finger * side * 0.011, y: middle.y - side * 0.019, width: side * 0.0026,
                        height: side * 0.026)), with: .color(light.line.opacity(0.55)))
        }
    }
}
