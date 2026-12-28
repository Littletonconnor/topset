import SwiftUI

/// A bike's flywheel spinning up, with the heart rate on its screen.
struct WheelPainter {
    let light: TrailLight
    let done: Double

    private static let hub = CGPoint(x: 122, y: 60)
    private static let radius: CGFloat = 45

    func paint(in context: GraphicsContext) {
        let round = { (width: CGFloat) in StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round) }
        let frames: [([CGPoint], CGFloat)] = [
            ([Self.hub, CGPoint(x: 62, y: 92), CGPoint(x: 30, y: 92)], 9), ([CGPoint(x: 64, y: 40), Self.hub], 8),
            ([CGPoint(x: 64, y: 42), CGPoint(x: 60, y: 18)], 7),
        ]
        for (points, width) in frames {
            context.stroke(Path { $0.addLines(points) }, with: .color(light.line), style: round(width))
        }
        screen(in: context)
        wheel(in: context)
    }

    private func screen(in context: GraphicsContext) {
        let ink = TrailLight.color(0x0A1E27)
        context.fill(
            Path(roundedRect: CGRect(x: 28, y: 9, width: 48, height: 31), cornerRadius: 6),
            with: .color(light.steel.dark))
        context.fill(
            Path(roundedRect: CGRect(x: 30.5, y: 11.5, width: 43, height: 26), cornerRadius: 4), with: .color(ink))
        let beats: [CGPoint] = [
            .init(x: 33, y: 26), .init(x: 41, y: 26), .init(x: 44, y: 22), .init(x: 47, y: 31), .init(x: 51, y: 15),
            .init(x: 55, y: 29), .init(x: 58, y: 25), .init(x: 71, y: 25),
        ]
        context.stroke(
            Path { $0.addLines(beats) }.trimmedPath(from: 0, to: done), with: .color(TrailLight.color(0xFF6B70)),
            style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
    }

    private func wheel(in context: GraphicsContext) {
        let (hub, radius, steel) = (Self.hub, Self.radius, light.steel)
        let disc = { (size: CGFloat) in Path(ellipseIn: CGRect(center: hub, radius: size)) }
        context.fill(disc(radius), with: .color(light.line))
        context.stroke(
            disc(radius - 3.4),
            with: .linearGradient(
                Gradient(colors: [.white, steel.bright, steel.dark]), startPoint: CGPoint(x: hub.x - 32, y: hub.y - 32),
                endPoint: CGPoint(x: hub.x + 32, y: hub.y + 32)), lineWidth: 6)
        context.fill(disc(radius - 8.6), with: .color(light.line.mix(with: .white, by: 0.1)))
        var turned = context
        turned.translateBy(x: hub.x, y: hub.y)
        turned.rotate(by: .radians(5 * (done - 1)))
        let blue = PlateSlab.Inks(PlateColor.blue)
        for spoke in 0..<5 {
            var arm = turned
            arm.rotate(by: .degrees(Double(spoke) * 72))
            arm.fill(
                LandPainter.shape([
                    CGPoint(x: -5, y: -9), CGPoint(x: -2.6, y: 9 - radius), CGPoint(x: 2.6, y: 9 - radius),
                    CGPoint(x: 5, y: -9),
                ]),
                with: .linearGradient(
                    Gradient(colors: [blue.light, blue.face, blue.shade]), startPoint: CGPoint(x: -5, y: 0),
                    endPoint: CGPoint(x: 5, y: 0)))
        }
        let crank = Path { $0.addLines([.zero, CGPoint(x: 0, y: 25)]) }
        turned.stroke(crank, with: .color(light.line), style: StrokeStyle(lineWidth: 6, lineCap: .round))
        turned.stroke(crank, with: .color(steel.bright), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        // A pedal stays level however far round the crank is.
        var pedal = turned
        pedal.translateBy(x: 0, y: 25)
        pedal.rotate(by: .radians(-5 * (done - 1)))
        pedal.fill(
            Path(roundedRect: CGRect(x: -10, y: -3, width: 20, height: 6.5), cornerRadius: 2.5),
            with: .color(TrailLight.color(0x0A1E27)))
        context.fill(
            disc(11), with: LandPainter.down([.white, steel.dark], from: hub.y - 11, to: hub.y + 11))
        context.fill(disc(6), with: .color(light.line))
    }
}
