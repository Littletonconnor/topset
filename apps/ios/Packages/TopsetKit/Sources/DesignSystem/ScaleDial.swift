import SwiftUI

/// The lifter's own scale standing on the horizon: the hand at the weight now, gold for how far it has moved, and a
/// flag at the goal. It says nothing to VoiceOver: the words over it do.
public struct ScaleDial: View {
    /// What it reads, in the lifter's unit.
    public struct Reading: Equatable, Sendable {
        let now: Double
        let from: Double?
        let goal: Double?

        /// - Parameters:
        ///   - from: an earlier weight, where the gold starts.
        ///   - goal: where the flag stands.
        public init(now: Double, from: Double? = nil, goal: Double? = nil) {
            self.now = now
            self.from = from
            self.goal = goal
        }
    }

    private let reading: Reading?
    private let light: TrailLight

    /// - Parameter reading: nil before the first weigh-in, for a dial with no numbers and no hand.
    init(_ reading: Reading?, light: TrailLight) {
        self.reading = reading
        self.light = light
    }

    public var body: some View {
        // The hand turns from the weight it was to the one now.
        Arriving { progress in
            Canvas { context, size in
                let shape = ScaleDialShape(size: size, reading: reading)
                let from = reading?.from ?? reading?.now ?? 0
                let hand = from + ((reading?.now ?? 0) - from) * progress
                ScalePainter(shape: shape, light: light, hand: hand).paint(in: context)
            }
        }
        .accessibilityHidden(true)
    }
}

private struct ScalePainter {
    let shape: ScaleDialShape
    let light: TrailLight
    /// Where the hand is on its way.
    let hand: Double

    private let ink = TrailLight.color(0x0B2B3A)
    private let radius = ScaleDialShape.radius

    func paint(in context: GraphicsContext) {
        // Only what is over the ground.
        var over = context
        over.clip(to: Path(CGRect(x: 0, y: 0, width: shape.size.width, height: shape.size.height)))
        face(in: over)
        if let from = shape.reading?.from { band(from: from, in: over) }
        for tick in shape.ticks { self.tick(tick, in: over) }
        if let goal = shape.reading?.goal { flag(at: shape.angle(goal), in: over) }
        if shape.reading != nil { hand(in: over) }
        hub(in: over)
        platform(in: context)
    }

    private func disc(_ radius: CGFloat) -> Path { Path(ellipseIn: CGRect(center: shape.center, radius: radius)) }

    private func face(in context: GraphicsContext) {
        let rim = radius + ScaleDialShape.ring
        let blue = PlateSlab.Inks(Palette.accent)
        context.fill(
            disc(rim),
            with: .linearGradient(
                Gradient(colors: [blue.light, blue.face, blue.shade]),
                startPoint: CGPoint(x: shape.center.x - radius, y: shape.center.y - radius),
                endPoint: CGPoint(x: shape.center.x + radius, y: shape.center.y)))
        context.stroke(disc(rim), with: .color(ink.opacity(0.6)), lineWidth: 1.2)
        context.fill(
            disc(radius),
            with: LandPainter.down(
                [0xFFFFFF, 0xEDF2F5].map(TrailLight.color), from: shape.center.y - radius, to: shape.center.y))
        context.stroke(disc(radius), with: .color(ink.opacity(0.35)), lineWidth: 1)
    }

    private func band(from: Double, in context: GraphicsContext) {
        let (start, end) = (shape.angle(from), shape.angle(hand))
        guard start != end else { return }
        let arc = Path { path in
            path.addArc(
                center: shape.center, radius: radius - 13, startAngle: min(start, end), endAngle: max(start, end),
                clockwise: false)
        }
        context.stroke(arc, with: .color(Palette.recordShape), lineWidth: 20)
    }

    private func tick(_ tick: ScaleDialShape.Tick, in context: GraphicsContext) {
        let line = Path { path in
            path.move(to: shape.point(tick.angle, out: radius - 4))
            path.addLine(to: shape.point(tick.angle, out: radius - (tick.isLong ? 23 : 14)))
        }
        context.stroke(
            line, with: .color(tick.isLong ? ink : TrailLight.color(0x7C8E99)), lineWidth: tick.isLong ? 3 : 1.5)
        guard let value = tick.value else { return }
        let place = shape.point(tick.angle, out: radius - 39)
        var turned = context
        turned.translateBy(x: place.x, y: place.y)
        turned.rotate(by: tick.angle + .degrees(90))
        turned.draw(
            Text(verbatim: "\(Int(value))").font(.system(size: 18, weight: .bold)).foregroundStyle(ink), at: .zero)
    }

    private func flag(at angle: Angle, in context: GraphicsContext) {
        let place = shape.point(angle, out: radius + 7)
        var turned = context
        turned.translateBy(x: place.x, y: place.y)
        turned.rotate(by: angle + .degrees(90))
        turned.fill(
            Path(roundedRect: CGRect(x: -1.6, y: -28, width: 3.2, height: 32), cornerRadius: 1.6), with: .color(ink))
        let cloth = LandPainter.shape(
            [(1.6, -28), (24, -28), (19, -20.5), (24, -13), (1.6, -13)].map { CGPoint(x: $0.0, y: $0.1) })
        turned.fill(cloth, with: .color(Palette.recordShape))
        turned.stroke(cloth, with: .color(ink.opacity(0.6)), lineWidth: 0.9)
    }

    private func hand(in context: GraphicsContext) {
        var turned = context
        turned.translateBy(x: shape.center.x, y: shape.center.y)
        turned.rotate(by: shape.angle(hand) + .degrees(90))
        let blade = LandPainter.shape(
            [(-6, 14), (-1.6, 16 - radius), (1.6, 16 - radius), (6, 14)].map { CGPoint(x: $0.0, y: $0.1) })
        turned.fill(blade.offsetBy(dx: 3, dy: 3), with: .color(ink.opacity(0.22)))
        let blue = PlateSlab.Inks(Palette.accent)
        turned.fill(
            blade,
            with: .linearGradient(
                Gradient(colors: [blue.face, blue.shade]), startPoint: CGPoint(x: -6, y: 0),
                endPoint: CGPoint(x: 6, y: 0)))
    }

    private func hub(in context: GraphicsContext) {
        context.fill(disc(17), with: .color(light.steel.dark))
        context.fill(disc(12), with: .color(light.steel.bright))
    }

    /// What the lifter stands on, lying along the ground.
    private func platform(in context: GraphicsContext) {
        let deck = CGRect(x: shape.center.x - radius + 6, y: shape.size.height - 5, width: radius * 2 - 12, height: 9)
        context.fill(
            Path(roundedRect: deck, cornerRadius: 4.5),
            with: LandPainter.down([light.steel.bright, light.steel.face], from: deck.minY, to: deck.maxY))
        context.fill(
            Path(roundedRect: deck.insetBy(dx: 8, dy: 2).offsetBy(dx: 0, dy: 7), cornerRadius: 2.5),
            with: .color(light.line.opacity(0.6)))
    }
}

#Preview {
    VStack {
        ScaleDial(.init(now: 182.4, from: 184, goal: 176), light: .day).frame(height: 200)
        ScaleDial(nil, light: .dusk).frame(height: 170)
    }
    .background(Color.cyan)
}
