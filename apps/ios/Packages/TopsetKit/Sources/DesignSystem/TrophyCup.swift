import SwiftUI

/// A trophy for a challenge won: a steel cup on a dark plinth with the
/// challenge's own plate on its front. Steel, because gold is a new best's.
/// Without a plate it stands dark against the light, for a trophy still to win. It fills
/// the frame it is given and says nothing to VoiceOver: the words beside it do.
public struct TrophyCup: View {
    /// The plate on a cup's front: what it was won at.
    public struct Mark: Hashable, Sendable {
        let symbol: String
        let color: PlateColor

        /// - Parameter symbol: an SF Symbol.
        public init(_ symbol: String, color: PlateColor) {
            self.symbol = symbol
            self.color = color
        }

        /// The first trophy, before anyone knows which challenge it comes from.
        public static let open = Mark("flag.checkered", color: .teal)
    }

    private let mark: Mark?

    /// A cup is this much taller than it is wide.
    public nonisolated static let tall: CGFloat = 1.25

    /// - Parameter mark: nil for one nobody has won yet.
    public init(_ mark: Mark?) {
        self.mark = mark
    }

    public var body: some View {
        GeometryReader { proxy in
            let fit = CupPainter.fit(proxy.size)
            Canvas { context, size in
                var context = context
                context.concatenate(CupPainter.fit(size))
                let painter = CupPainter()
                if mark == nil { painter.shaded(in: context) } else { painter.paint(in: context) }
            }
            if let mark {
                TrophyPlate(mark.symbol, color: mark.color, size: CupPainter.plate.width * fit.a)
                    .position(CupPainter.plate.center.applying(fit))
            }
        }
        .aspectRatio(1 / Self.tall, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// Draws a cup 120 wide and 150 tall.
struct CupPainter {
    static let size = CGSize(width: 120, height: 150)
    /// Where the challenge's plate goes.
    static let plate = CGRect(center: CGPoint(x: 60, y: 51), radius: 22)

    private static let steel = [0xDCE6EC, 0xFFFFFF, 0xDCE6EC, 0x9FB3BF, 0x5F7884].map { TrailLight.color($0) }
    private static let stops: [CGFloat] = [0, 0.2, 0.46, 0.8, 1]
    private static let cream = TrailLight.color(0xFFF6D8)
    /// The plinth, and the whole of a cup still to win.
    private static let dark = [0x2F6472, 0x1C4552, 0x0F2733].map { TrailLight.color($0) }
    private static let handles = StrokeStyle(lineWidth: 7.5, lineCap: .round)

    /// Takes the cup's own points into a frame, standing on its foot in the middle.
    static func fit(_ frame: CGSize) -> CGAffineTransform {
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
    }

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

#Preview {
    HStack(alignment: .bottom) {
        TrophyCup(.init("figure.run", color: .green)).frame(height: 160)
        TrophyCup(.init("trophy", color: .red)).frame(height: 80)
        TrophyCup(nil).frame(height: 80)
    }
    .padding()
    .background(TrailLight.day.sky[2])
}
