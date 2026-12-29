import SwiftUI

/// A tape measure pulled out along the ground: a pointer at the last reading and gold for how far it has moved. It
/// says nothing to VoiceOver: the words over it do.
public struct TapeMeasure: View {
    /// What it reads, in the lifter's unit.
    public struct Reading: Equatable, Sendable {
        let now: Double
        let from: Double?
        /// The parts between two numbers: eighths of an inch, halves of a centimetre.
        let parts: Int

        /// - Parameters:
        ///   - from: an earlier reading, where the gold starts.
        ///   - isMetric: marked in centimetres rather than inches.
        public init(now: Double, from: Double? = nil, isMetric: Bool = false) {
            self.now = now
            self.from = from
            parts = isMetric ? 2 : 8
        }
    }

    private let reading: Reading
    private let light: TrailLight

    init(_ reading: Reading, light: TrailLight) {
        self.reading = reading
        self.light = light
    }

    public var body: some View {
        Arriving { progress in
            Canvas { context, size in
                TapePainter(shape: .init(size: size, reading: reading), light: light, progress: progress)
                    .paint(in: context)
            }
        }
        .accessibilityHidden(true)
    }
}

private struct TapePainter {
    let shape: TapeMeasureShape
    let light: TrailLight
    let progress: Double

    private let ink = TrailLight.color(0x0B2B3A)

    /// Where the pointer is on its way from the earlier reading.
    private var pointed: CGFloat {
        let from = shape.across(shape.reading.from ?? shape.reading.now)
        return from + (shape.pointer - from) * progress
    }

    func paint(in context: GraphicsContext) {
        ribbon(in: context)
        PlateFacePainter(radius: TapeMeasureShape.drum / 2, inks: .init(Palette.accent), hub: light.steel)
            .paint(at: shape.middle, in: context)
        let mouth = CGRect(x: shape.mouth, y: shape.top - 3, width: 26, height: TapeMeasureShape.ribbon + 6)
        context.fill(
            Path(roundedRect: mouth, cornerRadius: 4),
            with: .linearGradient(
                Gradient(colors: [0x2F5364, 0x0F2A36].map(TrailLight.color)),
                startPoint: CGPoint(x: mouth.minX, y: 0), endPoint: CGPoint(x: mouth.maxX, y: 0)))
        pointer(in: context)
    }

    private func ribbon(in context: GraphicsContext) {
        let tape = CGRect(x: -20, y: shape.top, width: shape.mouth + 26, height: TapeMeasureShape.ribbon)
        context.fill(
            Path(tape),
            with: LandPainter.down(
                [0xFFFDF3, 0xF3EBD2, 0xCFC5A6].map(TrailLight.color), from: tape.minY, to: tape.maxY)
        )
        var on = context
        on.clip(to: Path(tape))
        if let from = shape.reading.from {
            let start = shape.across(from)
            on.fill(
                Path(CGRect(x: min(start, pointed), y: shape.top, width: abs(start - pointed), height: 16)),
                with: .color(Palette.recordShape))
        }
        for tick in shape.ticks {
            let line = Path { path in
                path.move(to: CGPoint(x: tick.x, y: shape.top))
                path.addLine(to: CGPoint(x: tick.x, y: shape.top + tick.length))
            }
            on.stroke(line, with: .color(ink), lineWidth: tick.length > 20 ? 2.2 : 1.2)
            if let value = tick.value {
                on.draw(
                    Text(verbatim: "\(value)").font(.system(size: 18, weight: .bold)).foregroundStyle(ink),
                    at: CGPoint(x: tick.x, y: shape.top + 33))
            }
        }
        context.stroke(Path(tape), with: .color(ink.opacity(0.45)), lineWidth: 1)
    }

    private func pointer(in context: GraphicsContext) {
        let tip = LandPainter.shape([
            CGPoint(x: pointed, y: shape.top + 4), CGPoint(x: pointed - 12, y: shape.top - 18),
            CGPoint(x: pointed + 12, y: shape.top - 18),
        ])
        let blue = PlateSlab.Inks(Palette.accent)
        context.fill(tip, with: LandPainter.down([blue.face, blue.shade], from: shape.top - 18, to: shape.top + 4))
        context.stroke(tip, with: .color(ink.opacity(0.6)), style: StrokeStyle(lineWidth: 1, lineJoin: .round))
    }
}

#Preview {
    VStack {
        TapeMeasure(.init(now: 33.5, from: 34), light: .day).frame(height: 168)
        TapeMeasure(.init(now: 85.1, from: 86.4, isMetric: true), light: .night).frame(height: 168)
    }
    .background(Color.cyan)
}
