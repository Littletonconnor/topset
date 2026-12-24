import SwiftUI

/// A gym round a lifter on a machine or in a class: the same land, now through
/// a window, its light on the floor, and on a treadmill the belt under their feet.
struct GymPainter {
    let layout: LiftSceneLayout
    let light: TrailLight

    private var width: CGFloat { layout.size.width }
    private var height: CGFloat { layout.size.height }
    /// Where the window meets the floor.
    private var sill: CGFloat { layout.floor }
    private var wall: Color { light == .day ? light.ground : light.line }

    func paint(in context: GraphicsContext) {
        window(in: context)
        if layout.place == .treadmill { treadmill(in: context) }
    }

    private func window(in context: GraphicsContext) {
        let floor =
            light == .day
            ? [TrailLight.color(0xC9D3D6), TrailLight.color(0x8FA0A6)]
            : [light.line.mix(with: light.rim, by: 0.26), light.line.mix(with: .black, by: 0.25)]
        context.fill(
            Path(CGRect(x: 0, y: sill, width: width, height: height - sill)),
            with: .linearGradient(
                Gradient(colors: floor), startPoint: CGPoint(x: 0, y: sill), endPoint: CGPoint(x: 0, y: height)))
        // The light that comes through each pane.
        for (start, end) in [(0.08, 0.38), (0.42, 0.84)] as [(CGFloat, CGFloat)] {
            let patch = LandPainter.shape([
                CGPoint(x: width * start, y: sill), CGPoint(x: width * end, y: sill),
                CGPoint(x: width * end + 14, y: height), CGPoint(x: width * start + 14, y: height),
            ])
            context.fill(patch, with: .color(light.rim.opacity(light == .day ? 0.35 : 0.13)))
        }
        var frame = Path()
        frame.addRect(CGRect(x: 0, y: 0, width: width, height: height * 0.055))
        frame.addRect(CGRect(x: 0, y: sill - 3, width: width, height: 4))
        for bar in [0.06, 0.4, 0.86] as [CGFloat] {
            frame.addRect(CGRect(x: width * bar, y: 0, width: 3.4, height: sill))
        }
        context.fill(frame, with: .color(wall))
    }

    private func treadmill(in context: GraphicsContext) {
        let metal = light.line.mix(with: light.rim, by: 0.62)
        let shade = metal.mix(with: light.line, by: 0.45)
        let middle = width * layout.across
        let deck = layout.ground
        let back = middle - height * 0.48
        let front = middle + height * 0.46
        let cast = CGRect(x: middle - height * 0.55, y: deck + 6, width: height * 1.1, height: 6)
        context.fill(Path(ellipseIn: cast), with: .color(light.shadow.opacity(0.4)))
        let round = { (line: CGFloat) in StrokeStyle(lineWidth: line, lineCap: .round) }
        context.stroke(
            Self.line(CGPoint(x: front - 4, y: deck), CGPoint(x: front + 4, y: deck - height * 0.38)),
            with: .color(shade), style: round(4))
        context.stroke(
            Self.line(CGPoint(x: front + 5, y: deck - height * 0.39), CGPoint(x: front - 11, y: deck - height * 0.34)),
            with: .color(metal), style: round(4.4))
        // The display, its screen toward the lifter.
        context.stroke(
            Self.line(CGPoint(x: front + 3, y: deck - height * 0.5), CGPoint(x: front, y: deck - height * 0.4)),
            with: .color(metal), style: round(5))
        context.stroke(
            Self.line(CGPoint(x: front + 1, y: deck - height * 0.49), CGPoint(x: front - 1.4, y: deck - height * 0.42)),
            with: .color(Palette.accent), style: round(1.6))
        let belt = CGRect(x: back, y: deck - 0.4, width: front - back, height: 7.5)
        context.fill(Path(roundedRect: belt, cornerRadius: 3.6), with: .color(shade))
        let top = CGRect(x: back, y: deck - 0.6, width: front - back, height: 3.4)
        context.fill(Path(roundedRect: top, cornerRadius: 1.7), with: .color(metal))
    }

    private static func line(_ start: CGPoint, _ end: CGPoint) -> Path {
        Path { path in
            path.move(to: start)
            path.addLine(to: end)
        }
    }
}
