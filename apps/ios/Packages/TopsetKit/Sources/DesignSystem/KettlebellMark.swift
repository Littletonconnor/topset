import SwiftUI

/// Draws a kettlebell standing on the start of its context.
struct KettlebellMark {
    let inks: PlateSlab.Inks
    let light: TrailLight

    private static let edge = GraphicsContext.Shading.color(TrailLight.color(0x061A26).opacity(0.75))

    func paint(in context: GraphicsContext) {
        let handle = Path { path in
            path.move(to: CGPoint(x: -6.2, y: -15))
            path.addCurve(
                to: CGPoint(x: -3.6, y: -30), control1: CGPoint(x: -9.5, y: -24), control2: CGPoint(x: -7.5, y: -30))
            path.addLine(to: CGPoint(x: 3.6, y: -30))
            path.addCurve(
                to: CGPoint(x: 6.2, y: -15), control1: CGPoint(x: 7.5, y: -30), control2: CGPoint(x: 9.5, y: -24))
        }
        let round = { (width: CGFloat) in StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round) }
        context.stroke(handle, with: Self.edge, style: round(5))
        let steel = light.steel
        context.stroke(
            handle, with: across([steel.bright, steel.face, steel.dark], from: -8, to: 8), style: round(3.4))
        let body = Path { path in
            path.move(to: CGPoint(x: -6, y: 0))
            path.addCurve(
                to: CGPoint(x: 0, y: -19.4), control1: CGPoint(x: -14, y: -4), control2: CGPoint(x: -13.5, y: -19))
            path.addCurve(to: CGPoint(x: 6, y: 0), control1: CGPoint(x: 13.5, y: -19), control2: CGPoint(x: 14, y: -4))
            path.closeSubpath()
        }
        context.fill(body, with: across([inks.light, inks.face, inks.shade], from: -10, to: 10))
        context.stroke(body, with: Self.edge, lineWidth: 1.1)
        let middle = CGPoint(x: 0, y: -9.2)
        context.fill(Path(ellipseIn: CGRect(center: middle, radius: 4.3)), with: .color(.white.opacity(0.92)))
        context.fill(Path(ellipseIn: CGRect(center: middle, radius: 2.2)), with: .color(inks.face))
        let shine = Path { path in
            path.addArc(
                center: CGPoint(x: -1, y: -9.5), radius: 8.4, startAngle: .degrees(194), endAngle: .degrees(256),
                clockwise: false)
        }
        context.stroke(shine, with: .color(.white.opacity(0.6)), style: round(1.6))
    }

    private func across(_ colors: [Color], from left: CGFloat, to right: CGFloat) -> GraphicsContext.Shading {
        .linearGradient(
            Gradient(colors: colors), startPoint: CGPoint(x: left, y: -10), endPoint: CGPoint(x: right, y: -4))
    }
}
