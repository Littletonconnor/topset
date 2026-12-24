import SwiftUI

/// Draws the rack and what is on it: two uprights and a beam, then each
/// level's bar with its plates, or its shelf with a pair of dumbbells. The
/// lifter's own is blue, the ones below it dark, the ones above faint.
struct RackPainter {
    let layout: RackLayout
    let bars: [RackBar]
    let mine: Int?
    let light: TrailLight
    let inks: RackInks

    init(layout: RackLayout, bars: [RackBar], mine: Int?, light: TrailLight) {
        self.layout = layout
        self.bars = bars
        self.mine = mine
        self.light = light
        inks = RackInks(light)
    }

    private var uprights: [CGFloat] { [layout.middle - layout.half, layout.middle + layout.half] }

    func paint(in context: GraphicsContext) {
        frame(in: context)
        for (level, bar) in bars.enumerated() {
            let height = layout.height(of: Double(level))
            var faint = context
            if level > mine ?? -1 { faint.opacity = 0.62 }
            switch bar.load {
            case .plates: barbell(bar.edges, level: level, at: height, in: faint)
            case .dumbbells(let size):
                shelf(under: layout.head(size), at: height, in: context)
                dumbbells(layout.head(size), level: level, at: height, in: faint)
            }
        }
    }

    private func metal(_ level: Int) -> RackInks.Metal {
        guard let mine, level <= mine else { return Array(repeating: inks.ahead, count: 3) }
        return level == mine ? RackInks.mine : inks.past
    }

    private func isReached(_ level: Int) -> Bool { mine.map { level <= $0 } ?? false }

    // MARK: The rack

    private func frame(in context: GraphicsContext) {
        let (crown, ground) = (layout.crown, layout.ground)
        for x in uprights {
            box(CGRect(x: x - 19, y: ground - 4, width: 38, height: 6), 2.5, inks.kit, in: context)
            box(CGRect(x: x - 5, y: crown, width: 10, height: ground - crown), 3, inks.post, in: context)
            // The edge the plate in the sky lights.
            let lit = x < layout.middle ? x + 2.6 : x - 4.1
            box(
                CGRect(x: lit, y: crown + 2, width: 1.5, height: ground - crown - 6), 0.7, light.rim.opacity(0.55),
                in: context)
            for hole in stride(from: crown + layout.step * 0.25, to: ground - 12, by: layout.step / 4) {
                context.fill(
                    Path(ellipseIn: CGRect(x: x - 1.5, y: hole - 1.5, width: 3, height: 3)), with: .color(inks.kit))
            }
        }
        let beam = CGRect(
            x: layout.middle - layout.half - 5, y: crown - 3, width: layout.half * 2 + 10, height: 8)
        box(beam, 3, inks.post, in: context)
        box(
            CGRect(x: beam.minX + 5, y: beam.minY + 1, width: beam.width - 10, height: 1.4), 0.7,
            light.rim.opacity(0.55), in: context)
    }

    // MARK: Barbells

    private func barbell(_ plates: [CGSize], level: Int, at height: CGFloat, in context: GraphicsContext) {
        let reached = isReached(level)
        let steel = reached ? inks.steel : inks.ahead
        let loaded = plates.reduce(0) { $0 + $1.width * layout.squeeze + RackLayout.gap }
        let reach = layout.half + RackLayout.collar + loaded + RackLayout.sleeve
        box(
            CGRect(x: layout.middle - reach, y: height - 2.6, width: reach * 2, height: 5.2), 2.4, steel, in: context)
        if reached {
            box(
                CGRect(x: layout.middle - reach + 2, y: height - 1.9, width: reach * 2 - 4, height: 1.2), 0.6,
                .white.opacity(0.6), in: context)
        }
        for side in [CGFloat(-1), 1] {
            var out = layout.half + RackLayout.collar
            box(centred(side * (out - 2), height, CGSize(width: 4, height: 12)), 1.4, steel, in: context)
            for plate in plates {
                let size = CGSize(width: plate.width * layout.squeeze, height: layout.step * 0.86 * plate.height)
                edge(centred(side * (out + size.width / 2), height, size), level: level, in: context)
                out += size.width + RackLayout.gap
            }
        }
        // The hooks the bar rests on.
        for x in uprights {
            box(CGRect(x: x - 6.5, y: height + 2, width: 13, height: 5), 1.6, inks.kit, in: context)
        }
    }

    // MARK: Dumbbells

    private func shelf(under head: CGSize, at height: CGFloat, in context: GraphicsContext) {
        box(
            CGRect(
                x: layout.middle - layout.half, y: height + head.height / 2, width: layout.half * 2, height: 4),
            2, inks.post, in: context)
    }

    private func dumbbells(_ head: CGSize, level: Int, at height: CGFloat, in context: GraphicsContext) {
        for side in [CGFloat(-1), 1] {
            let middle = side * layout.half * 0.62
            box(
                centred(middle, height, CGSize(width: 26, height: 6)), 2,
                isReached(level) ? inks.steel : inks.ahead, in: context)
            for end in [CGFloat(-1), 1] {
                edge(centred(middle + end * (8 + head.width / 2), height, head), level: level, in: context)
            }
        }
    }

    // MARK: Parts

    /// A plate or a dumbbell's head from the side, lit from above.
    private func edge(_ rect: CGRect, level: Int, in context: GraphicsContext) {
        let shape = Path(roundedRect: rect, cornerRadius: min(3.4, rect.width * 0.34))
        context.fill(
            shape,
            with: .linearGradient(
                Gradient(stops: zip(metal(level), [0, 0.35, 1]).map { Gradient.Stop(color: $0, location: $1) }),
                startPoint: CGPoint(x: rect.midX, y: rect.minY), endPoint: CGPoint(x: rect.midX, y: rect.maxY)))
        guard isReached(level), rect.height > 8 else { return }
        box(
            CGRect(
                x: rect.minX + rect.width * 0.2, y: rect.minY + 3, width: max(0.9, rect.width * 0.13),
                height: rect.height - 6),
            0.6, .white.opacity(0.38), in: context)
    }

    /// A box around a point this far from the rack's middle.
    private func centred(_ aside: CGFloat, _ height: CGFloat, _ size: CGSize) -> CGRect {
        CGRect(
            x: layout.middle + aside - size.width / 2, y: height - size.height / 2, width: size.width,
            height: size.height)
    }

    private func box(_ rect: CGRect, _ radius: CGFloat, _ color: Color, in context: GraphicsContext) {
        context.fill(Path(roundedRect: rect, cornerRadius: radius), with: .color(color))
    }
}
