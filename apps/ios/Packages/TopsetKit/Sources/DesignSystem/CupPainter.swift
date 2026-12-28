import SwiftUI

/// Draws a cup 120 wide and 150 tall.
struct CupPainter {
    nonisolated static let size = CGSize(width: 120, height: 150)
    /// Where the challenge's plate goes.
    static let plate = CGRect(center: CGPoint(x: 60, y: 51), radius: 22)
    /// The mouth of the cup, seen from a little above.
    nonisolated static let opening = CGRect(x: 26, y: 11.4, width: 68, height: 5.2)

    private static let steel = [0xDCE6EC, 0xFFFFFF, 0xDCE6EC, 0x9FB3BF, 0x5F7884].map { TrailLight.color($0) }
    private static let stops: [CGFloat] = [0, 0.2, 0.46, 0.8, 1]
    private static let cream = TrailLight.color(0xFFF6D8)
    /// The plinth, and the whole of a cup still to win.
    private static let dark = [0x2F6472, 0x1C4552, 0x0F2733].map { TrailLight.color($0) }
    private static let handles = StrokeStyle(lineWidth: 7.5, lineCap: .round)

    /// Takes the cup's own points into a frame, standing on its foot in the middle.
    nonisolated static func fit(_ frame: CGSize) -> CGAffineTransform {
        let scale = min(frame.width / size.width, frame.height / size.height)
        return CGAffineTransform(
            a: scale, b: 0, c: 0, d: scale, tx: (frame.width - size.width * scale) / 2,
            ty: frame.height - size.height * scale)
    }

    func paint(in context: GraphicsContext) {
        handles(in: context)
        let steel = across(from: 27, to: 93)
        context.fill(stem, with: across(from: 46, to: 74))
        context.fill(bowl, with: steel)
        context.stroke(
            shine, with: .color(.white.opacity(0.6)), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        context.fill(lip, with: steel)
        context.fill(
            Path(roundedRect: CGRect(x: 26, y: 14, width: 40, height: 3), cornerRadius: 1.5),
            with: .color(.white.opacity(0.65)))
        context.fill(collar, with: across(from: 40, to: 80))
        plinth(in: context)
        details(in: context)
    }

    /// A band of light on its way across the bowl.
    ///
    /// - Parameter share: 0 before it reaches the cup, 1 once it has passed.
    func gleam(_ share: Double, in context: GraphicsContext) {
        guard share > 0, share < 1 else { return }
        var steel = context
        steel.clip(to: bowl)
        let x = 10 + 100 * share
        let band = LandPainter.shape([
            CGPoint(x: x + 6, y: 10), CGPoint(x: x + 24, y: 10), CGPoint(x: x - 2, y: 96), CGPoint(x: x - 20, y: 96),
        ])
        steel.fill(band, with: .color(.white.opacity(0.8 * sin(share * .pi))))
    }

    /// What only shows close to: the opening, two lines engraved under the lip, the grip on the stem, as on
    /// a bar, and a steel nameplate on the plinth.
    private func details(in context: GraphicsContext) {
        context.fill(
            Path(ellipseIn: Self.opening),
            with: .linearGradient(
                Gradient(colors: [Self.steel[4], Self.steel[3]]), startPoint: CGPoint(x: 26, y: 0),
                endPoint: CGPoint(x: 94, y: 0)))
        var engraved = context
        engraved.clip(to: bowl)
        for y in [26.5, 86] as [CGFloat] {
            for (drop, ink) in [(0, Color.black.opacity(0.2)), (1, Color.white.opacity(0.6))] as [(CGFloat, Color)] {
                let line = Path { path in
                    path.move(to: CGPoint(x: 26, y: y + drop))
                    path.addQuadCurve(to: CGPoint(x: 94, y: y + drop), control: CGPoint(x: 60, y: y + drop + 3))
                }
                engraved.stroke(line, with: .color(ink), lineWidth: 0.9)
            }
        }
        var grip = context
        grip.clip(to: stem)
        let cuts = Path { path in
            for x in stride(from: CGFloat(28), to: 92, by: 3.2) {
                path.move(to: CGPoint(x: x, y: 94))
                path.addLine(to: CGPoint(x: x + 14, y: 108))
                path.move(to: CGPoint(x: x + 14, y: 94))
                path.addLine(to: CGPoint(x: x, y: 108))
            }
        }
        grip.stroke(cuts, with: .color(.black.opacity(0.17)), lineWidth: 0.7)
        nameplate(in: context)
    }

    private func nameplate(in context: GraphicsContext) {
        let plate = CGRect(x: 43, y: 126.5, width: 34, height: 13)
        context.fill(Path(roundedRect: plate, cornerRadius: 2), with: across(from: plate.minX, to: plate.maxX))
        for x in [plate.minX + 3, plate.maxX - 3] {
            context.fill(
                Path(ellipseIn: CGRect(center: CGPoint(x: x, y: plate.midY), radius: 1)), with: .color(Self.steel[4]))
        }
        for (y, inset) in [(plate.midY - 2, CGFloat(7)), (plate.midY + 2, 10)] {
            LitEdge(
                from: CGPoint(x: plate.minX + inset, y: y), to: CGPoint(x: plate.maxX - inset, y: y), width: 1.2,
                opacity: 0.8
            )
            .paint(Self.steel[4], in: context)
        }
    }

    private var lip: Path { Path(roundedRect: CGRect(x: 22, y: 12, width: 76, height: 11), cornerRadius: 5.5) }
    private var collar: Path { Path(roundedRect: CGRect(x: 40, y: 108, width: 40, height: 8), cornerRadius: 3) }
    private var foot: Path {
        LandPainter.shape([
            CGPoint(x: 34, y: 116), CGPoint(x: 86, y: 116), CGPoint(x: 91.5, y: 149.5), CGPoint(x: 28.5, y: 149.5),
        ])
    }

    private var bowl: Path {
        Path { path in
            path.move(to: CGPoint(x: 27, y: 19))
            path.addLine(to: CGPoint(x: 93, y: 19))
            path.addCurve(
                to: CGPoint(x: 60, y: 94), control1: CGPoint(x: 94.5, y: 59), control2: CGPoint(x: 86, y: 89))
            path.addCurve(
                to: CGPoint(x: 27, y: 19), control1: CGPoint(x: 34, y: 89), control2: CGPoint(x: 25.5, y: 59))
            path.closeSubpath()
        }
    }

    private var stem: Path {
        LandPainter.shape([
            CGPoint(x: 50, y: 90), CGPoint(x: 70, y: 90), CGPoint(x: 73.5, y: 113), CGPoint(x: 46.5, y: 113),
        ])
    }

    /// The light down the bowl's near side.
    private var shine: Path {
        Path { path in
            path.move(to: CGPoint(x: 36, y: 26))
            path.addCurve(
                to: CGPoint(x: 50, y: 81), control1: CGPoint(x: 36, y: 54), control2: CGPoint(x: 41, y: 72))
        }
    }

    private func handles(in context: GraphicsContext) {
        context.stroke(
            handle(left: true),
            with: .linearGradient(
                Gradient(colors: [Self.steel[1], Self.steel[0], Self.steel[3]]), startPoint: CGPoint(x: 12, y: 31),
                endPoint: CGPoint(x: 38, y: 68)), style: Self.handles)
        context.stroke(handle(left: false), with: .color(Self.steel[3]), style: Self.handles)
    }

    private func handle(left: Bool) -> Path {
        // The right one is the left one turned over.
        let at = { (x: CGFloat, y: CGFloat) in CGPoint(x: left ? x : 120 - x, y: y) }
        return Path { path in
            path.move(to: at(29, 31))
            path.addLine(to: at(15, 31))
            path.addCurve(to: at(12.5, 33.5), control1: at(13.5, 31), control2: at(12.5, 32))
            path.addCurve(to: at(38, 68), control1: at(13, 54), control2: at(21, 65))
        }
    }

    private func plinth(in context: GraphicsContext) {
        context.fill(
            foot,
            with: .linearGradient(
                Gradient(colors: Self.dark),
                startPoint: CGPoint(x: 29, y: 0), endPoint: CGPoint(x: 91, y: 0)))
        LitEdge(from: CGPoint(x: 35, y: 117.5), to: CGPoint(x: 85, y: 117.5), width: 2.4).paint(Self.cream, in: context)
        LitEdge(from: CGPoint(x: 34, y: 120), to: CGPoint(x: 30.5, y: 145), width: 1.8, opacity: 0.55)
            .paint(Self.cream, in: context)
    }

    /// Steel lit from the left, across a part this wide.
    private func across(from left: CGFloat, to right: CGFloat) -> GraphicsContext.Shading {
        .linearGradient(
            Gradient(stops: zip(Self.steel, Self.stops).map { .init(color: $0, location: $1) }),
            startPoint: CGPoint(x: left, y: 0), endPoint: CGPoint(x: right, y: 0))
    }
}

extension CupPainter {
    /// One still to win: the same cup standing dark against the light, a bright edge on the side it comes from,
    /// and an empty place where its plate goes.
    func shaded(in context: GraphicsContext) {
        var edge = context
        edge.translateBy(x: -1.8, y: -1.6)
        whole(.color(Self.cream), in: edge)
        whole(
            .linearGradient(
                Gradient(colors: Self.dark), startPoint: CGPoint(x: 14, y: 0), endPoint: CGPoint(x: 106, y: 0)),
            in: context)
        let place = Path(ellipseIn: Self.plate)
        context.fill(place, with: .color(.white.opacity(0.1)))
        context.stroke(place, with: .color(Self.cream.opacity(0.45)), lineWidth: 1.6)
        context.fill(
            Path(ellipseIn: CGRect(center: Self.plate.center, radius: 4)), with: .color(Self.cream.opacity(0.45)))
    }

    /// Every part of it in one ink.
    private func whole(_ ink: GraphicsContext.Shading, in context: GraphicsContext) {
        for side in [true, false] { context.stroke(handle(left: side), with: ink, style: Self.handles) }
        for part in [stem, bowl, lip, collar, foot] { context.fill(part, with: ink) }
    }
}
