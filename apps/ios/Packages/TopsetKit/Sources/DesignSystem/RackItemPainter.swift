import SwiftUI

/// Draws what stands on a rack for cardio: a shoe, a boot, a wheel, goggles or a
/// stopwatch, each standing at the start of its context. Its inks are the plates' own, so gold is a new best.
struct RackItemPainter {
    let inks: PlateSlab.Inks
    let light: TrailLight

    static let line = TrailLight.color(0x061A26).opacity(0.8)
    static let rubber = TrailLight.color(0x122B38)

    /// A kettlebell and a plate are the rack's own.
    func paint(_ item: RackItem, in context: GraphicsContext) {
        switch item {
        case .kettlebell, .plate: break
        case .shoe: shoe(in: context)
        case .boot: boot(in: context)
        case .wheel: wheel(in: context)
        case .goggles: goggles(in: context)
        case .stopwatch: stopwatch(in: context)
        }
    }

    // MARK: Shoes

    /// A running shoe, its toe to the right.
    private func shoe(in context: GraphicsContext) {
        var context = context
        context.scaleBy(x: 1.08, y: 1.08)
        let upper = Path { path in
            path.move(to: at(-15.5, -6))
            path.addCurve(to: at(-16, -22.5), control1: at(-17.5, -12), control2: at(-16.5, -19))
            path.addCurve(to: at(-11.5, -21), control1: at(-14, -24.5), control2: at(-12.5, -23))
            path.addCurve(to: at(-3.5, -21), control1: at(-9.5, -17.5), control2: at(-6, -17.5))
            path.addCurve(to: at(1.8, -21.6), control1: at(-2, -24), control2: at(0.8, -24))
            path.addCurve(to: at(13, -12.5), control1: at(4, -16.5), control2: at(9, -14))
            path.addCurve(to: at(17.6, -6), control1: at(17, -11), control2: at(18, -8.5))
            path.closeSubpath()
        }
        context.fill(upper, with: fabric(from: at(-6, -24), to: at(4, -4)))
        outline(upper, in: context)
        let collar = Path { path in
            path.move(to: at(-14.8, -20.5))
            path.addCurve(to: at(-2.6, -18.5), control1: at(-11, -14), control2: at(-6, -14.5))
        }
        context.stroke(collar, with: .color(Self.line.opacity(0.55)), style: round(1.3))
        for lace in [at(0.6, -18), at(3.8, -15.3), at(7.4, -13.2)] {
            stroke(at(lace.x - 2.2, lace.y + 2.6), at(lace.x + 1.3, lace.y - 0.9), 1.7, in: context)
        }
        stroke(at(-10.5, -7), at(-6.8, -13), 2.1, in: context)
        stroke(at(-5.5, -7), at(-2.2, -12.4), 2.1, in: context)
        let sole = Path { path in
            path.move(to: at(-16.5, -6.6))
            path.addLine(to: at(17.8, -6.6))
            path.addCurve(to: at(16.5, -0.7), control1: at(20.5, -6), control2: at(20, -2.5))
            path.addCurve(to: at(11, 0), control1: at(15, 0), control2: at(13, 0))
            path.addLine(to: at(-14, 0))
            path.addCurve(to: at(-16.5, -6.6), control1: at(-18.5, 0), control2: at(-18.5, -4))
            path.closeSubpath()
        }
        context.fill(sole, with: foam)
        outline(sole, in: context)
    }

    /// A hiking boot: a padded ankle, a round toe cap and a deep tread.
    private func boot(in context: GraphicsContext) {
        let upper = Path { path in
            path.move(to: at(-14.5, -6))
            path.addCurve(to: at(-14.5, -24), control1: at(-16, -12), control2: at(-15.5, -19))
            path.addCurve(to: at(-2, -25), control1: at(-13.5, -27), control2: at(-4, -27.5))
            path.addCurve(to: at(6, -16.5), control1: at(-1, -20.5), control2: at(2, -17.5))
            path.addCurve(to: at(17, -6), control1: at(12, -15.5), control2: at(16.5, -13))
            path.closeSubpath()
        }
        context.fill(upper, with: fabric(from: at(-8, -26), to: at(6, -4)))
        var inside = context
        inside.clip(to: upper)
        for patch in [
            CGRect(x: 8.5, y: -14, width: 17, height: 18), CGRect(x: -22.5, y: -12.5, width: 13, height: 17),
            CGRect(x: -16.5, y: -29.1, width: 16, height: 7.2),
        ] {
            inside.fill(Path(ellipseIn: patch), with: .color(Self.line.opacity(0.74)))
        }
        outline(upper, in: context)
        for lace in [at(-2.8, -20.8), at(-0.2, -17), at(4, -14.8)] {
            stroke(at(lace.x - 3.2, lace.y + 2), at(lace.x + 0.8, lace.y), 1.7, in: context)
        }
        let sole = Path { path in
            path.move(to: at(-16, -6))
            path.addLine(to: at(18, -6))
            path.addCurve(to: at(17, 0), control1: at(19.5, -4.5), control2: at(19, -2))
            for tread in stride(from: 13, through: -15, by: -5.6) as StrideThrough<CGFloat> {
                path.addLine(to: at(tread + 1.4, 0))
                path.addLine(to: at(tread + 0.7, -1.6))
                path.addLine(to: at(tread - 0.9, -1.6))
                path.addLine(to: at(tread - 1.6, 0))
            }
            path.addCurve(to: at(-16, -6), control1: at(-18, -1.5), control2: at(-17.5, -4.5))
            path.closeSubpath()
        }
        context.fill(sole, with: foam)
        outline(sole, in: context)
    }

    // MARK: Inks

    private var foam: GraphicsContext.Shading {
        .linearGradient(
            Gradient(colors: [.white, light.steel.bright, light.steel.face]), startPoint: at(0, -6.6), endPoint: .zero)
    }

    func fabric(from start: CGPoint, to end: CGPoint) -> GraphicsContext.Shading {
        .linearGradient(Gradient(colors: [inks.light, inks.face, inks.shade]), startPoint: start, endPoint: end)
    }

    func outline(_ path: Path, in context: GraphicsContext) {
        context.stroke(path, with: .color(Self.line), style: round(1.2))
    }

    /// A white line from one place to another: a lace, a stripe, a spoke.
    func stroke(_ start: CGPoint, _ end: CGPoint, _ width: CGFloat, in context: GraphicsContext) {
        let line = Path { path in
            path.move(to: start)
            path.addLine(to: end)
        }
        context.stroke(line, with: .color(.white.opacity(0.95)), style: round(width))
    }

    func round(_ width: CGFloat) -> StrokeStyle {
        StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)
    }

    func disc(_ middle: CGPoint, _ radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(center: middle, radius: radius))
    }

    func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
}

#Preview {
    KettlebellRack(
        [
            .init(id: "a", name: "Runs", bells: [false, false, true], detail: "37 min", color: .blue, item: .shoe),
            .init(id: "b", name: "Walks", bells: [false, true], detail: "24 min", color: .blue, item: .boot),
            .init(id: "c", name: "Rides", bells: [false, true], detail: "80 min", color: .blue, item: .wheel),
            .init(id: "d", name: "Swims", bells: [false, true], detail: "30 min", color: .blue, item: .goggles),
            .init(id: "e", name: "Rows", bells: [false, true], detail: "9 min", color: .blue, item: .stopwatch),
        ], light: .day
    )
    .frame(width: 402)
    .background(Color.cyan)
}
