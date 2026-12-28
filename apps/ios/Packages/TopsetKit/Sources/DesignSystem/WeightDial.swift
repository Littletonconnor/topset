import SwiftUI

/// A scale's dial: the hand is at the weight now, and the blue band is how
/// far it has moved, or has left to go. With no weight yet the hand rests at
/// nothing. It says nothing to VoiceOver: the words beside it do.
public struct WeightDial: View {
    private let now: Double?
    private let mark: Double
    private let isSmall: Bool

    @Environment(\.colorScheme) private var scheme

    /// Its size on a card.
    public nonisolated static let size = CGSize(width: 220, height: 164)

    /// The trailing side of a card that words beside it stay out of.
    public nonisolated static let aside: CGFloat = 178

    /// - Parameters:
    ///   - now: the weight in the lifter's unit.
    ///   - from: where the band starts: an earlier weight, or a target.
    ///   - isSmall: a tile, with no numbers on it.
    public init(now: Double?, from: Double? = nil, isSmall: Bool = false) {
        self.now = now
        mark = from ?? now ?? Self.rest
        self.isSmall = isSmall
    }

    public var body: some View {
        // The hand turns from the weight it was to the one now.
        Arriving { progress in
            Canvas { context, size in
                let now = now ?? Self.rest
                let shape = WeightDialShape(size: size, now: now, mark: mark, isSmall: isSmall)
                paint(shape, hand: mark + (now - mark) * progress, in: context)
            }
        }
        .frame(width: isSmall ? nil : Self.size.width, height: isSmall ? nil : Self.size.height)
        .accessibilityHidden(true)
    }

    /// Where an unused scale's hand points: straight up, on a dial with no numbers.
    private static let rest = 100.0

    private var isDark: Bool { scheme == .dark }

    private func paint(_ shape: WeightDialShape, hand: Double, in context: GraphicsContext) {
        let (center, radius, unit) = (shape.center, shape.radius, shape.unit)
        rim(shape, in: context)
        let face = isDark ? [0x30343C, 0x1D2026] : [0xFFFFFF, 0xF1F3F6]
        context.fill(
            Path(ellipseIn: CGRect(center: center, radius: radius - 9.5 * unit)),
            with: .radialGradient(
                Gradient(colors: face.map(TrailLight.color)), center: CGPoint(x: center.x, y: center.y - radius * 0.3),
                startRadius: 0, endRadius: radius))
        if now != nil { band(shape, to: hand, in: context) }
        for tick in shape.ticks {
            let angle = shape.angle(tick.value)
            var line = Path()
            line.move(to: shape.point(angle, out: radius - 12 * unit))
            line.addLine(to: shape.point(angle, out: radius - (tick.isLong ? 27 : 21) * unit))
            context.stroke(
                line, with: .color(tick.isLong ? Palette.ink : Palette.ink3),
                lineWidth: (tick.isLong ? 2.6 : 1.5) * unit)
            if tick.isLong, now != nil, !isSmall { number(tick.value, at: angle, shape, in: context) }
        }
        self.hand(shape, at: hand, in: context)
    }

    /// The steel ring, lit from above.
    private func rim(_ shape: WeightDialShape, in context: GraphicsContext) {
        let ring = Path(ellipseIn: CGRect(center: shape.center, radius: shape.radius))
        var raised = context
        raised.addFilter(.shadow(color: .black.opacity(isDark ? 0.6 : 0.25), radius: 12 * shape.unit, y: 3))
        raised.fill(
            ring,
            with: .linearGradient(
                Gradient(colors: [0xFBFCFD, 0xC3C9D2, 0xEEF1F4, 0x9AA1AD, 0x707784].map(TrailLight.color)),
                startPoint: shape.at(-0.7, -0.8), endPoint: shape.at(0.7, 0.5)))
        context.fill(
            Path(ellipseIn: CGRect(center: shape.center, radius: shape.radius - 8 * shape.unit)),
            with: .color(TrailLight.color(isDark ? 0x0B0D11 : 0x8A909B)))
    }

    /// From the mark to the hand, brightest at the hand.
    private func band(_ shape: WeightDialShape, to hand: Double, in context: GraphicsContext) {
        let (from, to) = (shape.angle(shape.mark), shape.angle(hand))
        guard from != to else { return }
        let arc = Path { path in
            path.addArc(
                center: shape.center, radius: shape.radius - 19 * shape.unit, startAngle: min(from, to),
                endAngle: max(from, to), clockwise: false)
        }
        context.stroke(
            arc,
            with: .linearGradient(
                Gradient(colors: [TrailLight.color(isDark ? 0x1B4C86 : 0xBFDDFF), Palette.accent]),
                startPoint: shape.point(from, out: shape.radius), endPoint: shape.point(to, out: shape.radius)),
            lineWidth: 15 * shape.unit)
    }

    private func number(_ value: Double, at angle: Angle, _ shape: WeightDialShape, in context: GraphicsContext) {
        var turned = context
        let place = shape.point(angle, out: shape.radius - 41 * shape.unit)
        turned.translateBy(x: place.x, y: place.y)
        turned.rotate(by: angle + .degrees(90))
        turned.draw(
            Text(verbatim: "\(Int(value))").font(.system(size: 16 * shape.unit, weight: .semibold))
                .foregroundStyle(Palette.ink),
            at: .zero)
    }

    private func hand(_ shape: WeightDialShape, at value: Double, in context: GraphicsContext) {
        let angle = shape.angle(value)
        let half = 4.4 * shape.unit
        let across = CGPoint(x: -sin(angle.radians) * half, y: cos(angle.radians) * half)
        let hub = shape.center
        var raised = context
        raised.addFilter(.shadow(color: .black.opacity(0.3), radius: 3, y: 1.5))
        raised.fill(
            LandPainter.shape([
                shape.point(angle, out: shape.radius - 13 * shape.unit),
                CGPoint(x: hub.x + across.x, y: hub.y + across.y), CGPoint(x: hub.x - across.x, y: hub.y - across.y),
            ]), with: .color(now == nil ? Palette.ink3 : Palette.accent))
        let cap = CGRect(center: hub, radius: 17 * shape.unit)
        context.fill(
            Path(ellipseIn: cap),
            with: LandPainter.down([0xF4F6F8, 0x8A909B].map(TrailLight.color), from: cap.minY, to: cap.maxY))
    }
}

#Preview {
    HStack {
        WeightDial(now: 82.7, from: 83.5)
        WeightDial(now: 215, from: 185)
        WeightDial(now: 182.4, from: 184.1, isSmall: true).frame(width: 56, height: 56)
    }
    .background(Palette.surface1)
}
