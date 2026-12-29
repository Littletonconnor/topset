import SwiftUI

/// The round things on a rack: a wheel, a stopwatch and goggles.
extension RackItemPainter {
    func wheel(in context: GraphicsContext) {
        let middle = at(0, -15.5)
        context.fill(disc(middle, 15), with: .color(Self.rubber))
        context.stroke(disc(middle, 14.7), with: .color(.white.opacity(0.18)), lineWidth: 0.8)
        context.fill(disc(middle, 11.5), with: fabric(from: at(-10, -25.5), to: at(10, -5.5)))
        context.stroke(disc(middle, 11.5), with: .color(Self.line), lineWidth: 0.7)
        context.fill(disc(middle, 8), with: .color(Self.rubber.mix(with: .white, by: 0.08)))
        context.stroke(disc(middle, 8), with: .color(Self.line), lineWidth: 0.7)
        for spoke in 0..<8 {
            let angle = Double(spoke) * .pi / 4 + 0.2
            stroke(middle, at(middle.x + 8 * cos(angle), middle.y + 8 * sin(angle)), 1.1, in: context)
        }
        context.fill(disc(middle, 2.9), with: .color(Self.rubber))
        context.fill(disc(middle, 1.6), with: .color(inks.face))
    }

    func stopwatch(in context: GraphicsContext) {
        let middle = at(0, -13)
        let crown = Path(roundedRect: CGRect(x: -2.5, y: -31.5, width: 5, height: 6), cornerRadius: 1.2)
        context.fill(crown, with: .color(light.steel.face))
        outline(crown, in: context)
        let button = Path { path in
            path.move(to: at(8.4, -22.4))
            path.addLine(to: at(10.2, -24.2))
        }
        context.stroke(button, with: .color(light.steel.dark), style: round(3.4))
        context.fill(disc(middle, 12.5), with: fabric(from: at(-9, -22), to: at(9, -4)))
        outline(disc(middle, 12.5), in: context)
        context.fill(disc(middle, 9), with: .color(.white))
        context.stroke(disc(middle, 9), with: .color(Self.line), lineWidth: 0.8)
        for tick in 0..<4 {
            let angle = Double(tick) * .pi / 2
            let mark = Path { path in
                path.move(to: at(middle.x + 6 * cos(angle), middle.y + 6 * sin(angle)))
                path.addLine(to: at(middle.x + 7.8 * cos(angle), middle.y + 7.8 * sin(angle)))
            }
            context.stroke(mark, with: .color(Self.rubber), lineWidth: 1)
        }
        let hand = Path { path in
            path.move(to: middle)
            path.addLine(to: at(3.5, middle.y - 4.8))
        }
        context.stroke(hand, with: .color(inks.face), style: round(1.7))
        context.fill(disc(middle, 1.4), with: .color(Self.rubber))
    }

    func goggles(in context: GraphicsContext) {
        let strap = Path { path in
            path.move(to: at(-15, -9.5))
            path.addCurve(to: at(15, -9.5), control1: at(-13, -24.5), control2: at(13, -24.5))
        }
        context.stroke(strap, with: .color(Self.line), style: round(4))
        context.stroke(strap, with: .color(inks.face), style: round(2.4))
        let bridge = Path { path in
            path.move(to: at(-3, -8.5))
            path.addLine(to: at(3, -8.5))
        }
        context.stroke(bridge, with: .color(Self.line), style: round(3))
        for x in [-8.8, 8.8] as [CGFloat] {
            let rim = Path(ellipseIn: CGRect(x: x - 7.8, y: -15.5, width: 15.6, height: 14))
            context.fill(rim, with: .color(light.steel.bright))
            outline(rim, in: context)
            context.fill(
                Path(ellipseIn: CGRect(x: x - 5.6, y: -13.4, width: 11.2, height: 9.8)),
                with: fabric(from: at(x - 5, -13.5), to: at(x + 5, -3.5)))
            stroke(at(x - 3, -10), at(x - 0.5, -11.5), 1.2, in: context)
        }
    }
}
