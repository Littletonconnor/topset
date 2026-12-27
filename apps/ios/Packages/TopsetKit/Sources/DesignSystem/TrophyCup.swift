import SwiftUI

/// A trophy for a challenge won: a steel cup on a dark plinth with the
/// challenge's own plate on its front. Steel, because gold is a new best's.
/// Without a plate it is only an outline, for a trophy still to win. It fills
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
                if mark == nil { painter.outline(in: context) } else { painter.paint(in: context) }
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
        context.fill(Path(roundedRect: CGRect(x: 22, y: 12, width: 76, height: 11), cornerRadius: 5.5), with: steel)
        context.fill(
            Path(roundedRect: CGRect(x: 26, y: 14, width: 40, height: 3), cornerRadius: 1.5),
            with: .color(.white.opacity(0.65)))
        context.fill(
            Path(roundedRect: CGRect(x: 40, y: 108, width: 40, height: 8), cornerRadius: 3),
            with: across(from: 40, to: 80))
        plinth(in: context)
    }

    /// One still to win.
    func outline(in context: GraphicsContext) {
        let cup = Path { path in
            path.move(to: CGPoint(x: 28, y: 20))
            path.addLine(to: CGPoint(x: 92, y: 20))
            path.addCurve(
                to: CGPoint(x: 67, y: 90), control1: CGPoint(x: 93, y: 54), control2: CGPoint(x: 86, y: 82))
            for (x, y) in [(67, 104), (77, 104), (77, 116), (43, 116), (43, 104), (53, 104), (53, 90)] {
                path.addLine(to: CGPoint(x: x, y: y))
            }
            path.addCurve(
                to: CGPoint(x: 28, y: 20), control1: CGPoint(x: 34, y: 82), control2: CGPoint(x: 27, y: 54))
            path.closeSubpath()
        }
        context.fill(cup, with: .color(.white.opacity(0.55)))
        let dashes = StrokeStyle(lineWidth: 2.6, lineJoin: .round, dash: [7, 5])
        for line in [cup, handle(left: true), handle(left: false)] {
            context.stroke(line, with: .color(TrailLight.color(0x3E7F8A)), style: dashes)
        }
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
        let style = StrokeStyle(lineWidth: 7.5, lineCap: .round)
        context.stroke(
            handle(left: true),
            with: .linearGradient(
                Gradient(colors: [Self.steel[1], Self.steel[0], Self.steel[3]]), startPoint: CGPoint(x: 12, y: 31),
                endPoint: CGPoint(x: 38, y: 68)), style: style)
        context.stroke(handle(left: false), with: .color(Self.steel[3]), style: style)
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
        let block = LandPainter.shape([
            CGPoint(x: 34, y: 116), CGPoint(x: 86, y: 116), CGPoint(x: 91.5, y: 149.5), CGPoint(x: 28.5, y: 149.5),
        ])
        context.fill(
            block,
            with: .linearGradient(
                Gradient(colors: [0x2F6472, 0x1C4552, 0x0F2733].map { TrailLight.color($0) }),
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
