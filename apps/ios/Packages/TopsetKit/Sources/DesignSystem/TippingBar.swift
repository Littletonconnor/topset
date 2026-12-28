import SwiftUI

/// Which of back then and today is the heavier.
public enum HeavierSide: Sendable { case then, now, level }

/// Then against now on one bar, balanced on a stand: the plates of back then on one end, and on the other the same
/// ones with a gold plate for what was added since, which tips it. It goes over a strip of land, on the trailing side.
struct TippingBar: View {
    let side: HeavierSide
    let light: TrailLight

    /// Where the stand is, in from the trailing edge.
    static let trailing: CGFloat = 57
    private static let half: CGFloat = 48
    /// How far it tips, in radians.
    static let tip = 0.2

    var body: some View {
        ZStack {
            Landscape(light: light, stage: .init(foot: 11, up: 43, trailing: Self.trailing, radius: 33))
            Arriving { progress in
                Canvas { context, size in
                    // On first, then it tips.
                    let on = side == .level ? 0 : Turns.share(0, of: 2, at: progress)
                    let over = Turns.share(1, of: 2, at: progress) + max(0, progress - 1) * 3
                    paint(added: on, tipped: over, size: size, in: context)
                }
            }
        }
        .accessibilityHidden(true)
    }

    private func paint(added: Double, tipped: Double, size: CGSize, in context: GraphicsContext) {
        let ground = size.height - 11
        let pivot = CGPoint(x: size.width - Self.trailing, y: ground - 38)
        let stand = LandPainter.shape([
            CGPoint(x: pivot.x - 1.6, y: pivot.y + 2), CGPoint(x: pivot.x - 9, y: ground + 1),
            CGPoint(x: pivot.x + 9, y: ground + 1), CGPoint(x: pivot.x + 1.6, y: pivot.y + 2),
        ])
        context.fill(
            stand,
            with: .linearGradient(
                Gradient(colors: [light.near.shade.mix(with: light.rim, by: 0.2), light.line]),
                startPoint: CGPoint(x: pivot.x - 9, y: 0), endPoint: CGPoint(x: pivot.x + 9, y: 0)))
        context.fill(
            Path(roundedRect: CGRect(x: pivot.x - 15, y: ground, width: 30, height: 3.6), cornerRadius: 1.6),
            with: .color(light.line))
        let way: Double = side == .now ? 1 : side == .then ? -1 : 0
        var bar = context
        bar.translateBy(x: pivot.x, y: pivot.y)
        bar.rotate(by: .radians(Self.tip * way * tipped))
        RodPainter(light: light, width: 3.4).paint(
            across: -Self.half...Self.half, grip: -12...12, line: { _ in 0 }, in: bar)
        for end in [-1, 1] as [Double] { load(end, extra: end == way ? added : 0, in: bar) }
        context.fill(
            Path(ellipseIn: CGRect(center: pivot, radius: 4.2)), with: .color(light.line))
        let cap = CGRect(center: pivot, radius: 2.6)
        context.fill(
            Path(ellipseIn: cap), with: LandPainter.down([.white, light.steel.dark], from: cap.minY, to: cap.maxY))
    }

    /// One end's plates, and the gold one part of the way on.
    private func load(_ end: Double, extra: Double, in context: GraphicsContext) {
        var out: CGFloat = 22
        let blue = PlateSlab.Inks(PlateColor.blue)
        let place = { (middle: CGFloat, slab: PlateSlab) in
            var placed = context
            placed.translateBy(x: CGFloat(end) * middle, y: 0)
            slab.paint(in: placed)
        }
        for slab in [
            PlateSlab(width: 6.5, height: 42, inks: blue), PlateSlab(width: 6.5, height: 42, inks: blue),
            PlateSlab(width: 4.5, height: 25, inks: .init(PlateColor.white)),
        ] {
            place(out + slab.width / 2, slab)
            out += slab.width + 0.5
        }
        if extra > 0 {
            place(out + 3 + CGFloat((1 - extra) * (1 - extra)) * 40, PlateSlab(width: 6, height: 33, inks: .gold))
            out += 6.5
        }
        place(out + 1.8, PlateSlab(width: 3, height: 8, inks: .clip))
    }
}

#Preview {
    VStack {
        TippingBar(side: .now, light: .day)
        TippingBar(side: .level, light: .dusk)
        TippingBar(side: .then, light: .night)
    }
    .frame(height: 280)
}
