import SwiftUI

/// The sun or the moon as a bumper plate: a lip, a dish with one groove, a
/// raised hub and the bore, all lit from the upper left, in a soft glow.
struct SunPlate {
    let frame: CGRect
    let inks: PlateInks
    let line: Color

    private var radius: CGFloat { frame.width / 2 }

    func paint(in context: GraphicsContext) {
        guard radius > 0 else { return }
        glow(in: context)
        let (rim, face, hub) = (inks.rim, inks.face, inks.hub)
        context.fill(
            disc(1),
            with: lit(
                1, [rim.mix(with: .white, by: 0.65), rim.mix(with: .white, by: 0.2), rim.mix(with: face, by: 0.55)]))
        context.fill(disc(0.9), with: lit(0.9, [face.mix(with: hub, by: 0.42), face, rim.mix(with: .white, by: 0.3)]))
        context.fill(
            disc(0.876), with: lit(0.876, [face.mix(with: rim, by: 0.5), face, face.mix(with: hub, by: 0.16)]))
        context.stroke(
            disc(0.63), with: lit(0.63, [hub.opacity(0.5), hub.opacity(0.12), .white.opacity(0.5)]),
            lineWidth: radius * 0.02)
        context.stroke(
            disc(0.606), with: lit(0.606, [.white.opacity(0.55), hub.opacity(0.25)]), lineWidth: radius * 0.01)
        // The hub stands proud of the dish, so it has a soft shade round it.
        context.fill(
            disc(0.42), with: round(from: 0.26, to: 0.42, [.init(color: hub.opacity(0.5), location: 0)], ending: hub))
        context.fill(disc(0.31), with: lit(0.31, [rim.mix(with: .white, by: 0.7), face.mix(with: hub, by: 0.12)]))
        context.fill(
            disc(0.285), with: lit(0.285, [rim.mix(with: .white, by: 0.25), rim.mix(with: face, by: 0.35)]))
        context.fill(disc(0.13), with: lit(0.13, [hub.mix(with: line, by: 0.28), hub.mix(with: face, by: 0.4)]))
        context.fill(disc(0.108), with: .color(hub.mix(with: line, by: 0.08)))
    }

    private func glow(in context: GraphicsContext) {
        let stops: [Gradient.Stop] = [
            .init(color: inks.rim.opacity(0.3), location: 0), .init(color: inks.rim.opacity(0.1), location: 0.4),
        ]
        context.fill(disc(1.75), with: round(from: 0.9, to: 1.75, stops, ending: inks.rim))
    }

    private func disc(_ share: CGFloat) -> Path {
        let inset = radius * (1 - share)
        return Path(ellipseIn: frame.insetBy(dx: inset, dy: inset))
    }

    private func lit(_ share: CGFloat, _ colors: [Color]) -> GraphicsContext.Shading {
        let (across, down) = (radius * share * 0.6, radius * share * 0.8)
        return .linearGradient(
            Gradient(colors: colors), startPoint: CGPoint(x: frame.midX - across, y: frame.midY - down),
            endPoint: CGPoint(x: frame.midX + across, y: frame.midY + down))
    }

    /// Fades to nothing at its outer edge.
    private func round(
        from inner: CGFloat, to outer: CGFloat, _ stops: [Gradient.Stop], ending color: Color
    ) -> GraphicsContext.Shading {
        .radialGradient(
            Gradient(stops: stops + [.init(color: color.opacity(0), location: 1)]), center: frame.center,
            startRadius: radius * inner, endRadius: radius * outer)
    }
}
