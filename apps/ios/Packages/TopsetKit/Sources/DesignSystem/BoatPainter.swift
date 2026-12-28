import SwiftUI

/// A rowing boat from above, its oars taking a stroke.
struct BoatPainter {
    let light: TrailLight
    let done: Double

    func paint(in context: GraphicsContext) {
        let size = CardioKit.drawn
        context.fill(
            Path(CGRect(x: -40, y: -40, width: size.width + 80, height: size.height + 80)),
            with: LandPainter.down(CardioKit.water(light), from: 0, to: size.height))
        for row in 0..<11 {
            let line = LandPainter.along(from: -6, to: size.width + 6) { x in
                6 + CGFloat(row) * 10 + 2 * sin(x * 0.07 + CGFloat(row) * 1.9)
            }
            context.stroke(
                line, with: .color(row.isMultiple(of: 2) ? .black.opacity(0.12) : .white.opacity(0.17)), lineWidth: 1.6)
        }
        var boat = context
        boat.translateBy(x: 92 - 12 * CGFloat(1 - done), y: 53 + 4 * CGFloat(1 - done))
        boat.rotate(by: .radians(-0.32))
        boat.scaleBy(x: 0.86, y: 0.86)
        hull(in: boat)
        for side in [-1, 1] as [CGFloat] { oar(side, in: boat) }
        boat.fill(Path(ellipseIn: CGRect(x: -7.5, y: -5.5, width: 11, height: 11)), with: .color(light.line))
        boat.fill(
            Path(ellipseIn: CGRect(x: -6.4, y: -4.4, width: 6.8, height: 6.8)),
            with: .color(light.line.mix(with: .white, by: 0.2)))
    }

    private func hull(in context: GraphicsContext) {
        // What each stroke left on the water.
        for side in [-1, 1] as [CGFloat] {
            for (place, radius) in [5, 3.9, 2.8].enumerated() {
                let ring = CGRect(center: CGPoint(x: -24 - CGFloat(place) * 22, y: side * 33), radius: radius)
                context.stroke(
                    Path(ellipseIn: ring), with: .color(.white.opacity(0.75 - 0.2 * Double(place))), lineWidth: 1.3)
            }
        }
        context.fill(
            Path(ellipseIn: CGRect(x: -80, y: -3, width: 164, height: 14)), with: .color(light.line.opacity(0.35)))
        let outline = Path { path in
            path.move(to: CGPoint(x: -84, y: 0))
            path.addQuadCurve(to: CGPoint(x: 84, y: 0), control: CGPoint(x: 0, y: -13))
            path.addQuadCurve(to: CGPoint(x: -84, y: 0), control: CGPoint(x: 0, y: 13))
        }
        context.fill(
            outline, with: LandPainter.down([0xFFF6DA, 0xFFE7A8, 0xD59A3C].map(TrailLight.color), from: -7, to: 7))
        context.fill(
            Path(ellipseIn: CGRect(x: -25, y: -3.9, width: 50, height: 7.8)), with: .color(TrailLight.color(0x7A4A20)))
        for seat in [-12, 0, 12] as [CGFloat] {
            context.fill(
                Path(CGRect(x: seat - 0.7, y: -3.4, width: 1.4, height: 6.8)), with: .color(TrailLight.color(0xC98F4C)))
        }
    }

    private func oar(_ side: CGFloat, in context: GraphicsContext) {
        var oar = context
        oar.translateBy(x: 3, y: side * 6)
        // Reaching at the start, pulled through at the end.
        oar.rotate(by: .radians(Double(side) * (0.36 - 0.72 * (1 - done))))
        let shaft = Path { $0.addLines([CGPoint(x: 0, y: -side * 4), CGPoint(x: 0, y: side * 32)]) }
        oar.stroke(shaft, with: .color(light.line), style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
        oar.stroke(shaft, with: .color(.white), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        let blade = CGRect(x: -4.5, y: side > 0 ? 30 : -43, width: 9, height: 13)
        oar.fill(Path(roundedRect: blade, cornerRadius: 2.5), with: .color(Palette.accent))
        oar.fill(
            Path(roundedRect: CGRect(x: -3, y: blade.minY + 2, width: 1.4, height: 9), cornerRadius: 0.7),
            with: .color(.white.opacity(0.6)))
    }
}
