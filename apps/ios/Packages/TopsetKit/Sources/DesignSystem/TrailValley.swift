import SwiftUI

/// The whole screen of the trail: one path across a valley to the plate on
/// the horizon, everyone's face where their week has taken them, and the
/// lifter's own stretch in blue. It fills its frame and keeps clear of
/// `covered` points at the bottom, where a panel floats.
public struct TrailValley<Face: View>: View {
    private let walkers: [TrailWalker]
    /// Whose stretch of the path is blue.
    private let me: String?
    private let light: TrailLight
    private let covered: CGFloat
    private let words: CGFloat
    private let face: (TrailWalker, CGFloat) -> Face
    @State private var memo = TrailCrowdMemo<TrailDepth>()

    /// - Parameters:
    ///   - words: points at the top that words take, so the sun stands under them, never behind.
    ///   - face: a person's round picture, drawn at the size it is given.
    public init(
        walkers: [TrailWalker], me: String?, light: TrailLight, covered: CGFloat, words: CGFloat = 0,
        @ViewBuilder face: @escaping (TrailWalker, CGFloat) -> Face
    ) {
        // The furthest is drawn first, so nearer faces stand in front.
        self.walkers = walkers.sorted { ($0.metres, $0.id) > ($1.metres, $1.id) }
        self.me = me
        self.light = light
        self.covered = covered
        self.words = words
        self.face = face
    }

    public var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let trail = TrailDepth(
                size: size, horizon: size.height * 0.33, foot: max(size.height - covered + 20, size.height * 0.5),
                furthest: walkers.first?.metres ?? 0)
            let crowd = memo.crowd(walkers, on: trail) {
                TrailCrowd(walkers, width: size.width) { metres in
                    let depth = trail.depth(metres)
                    return .init(tip: trail.point(depth), face: trail.face(50, at: depth))
                }
            }
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    ValleyPainter(
                        trail: trail, light: light, mine: walkers.first { $0.id == me }?.metres, words: words
                    )
                    .paint(in: context)
                }
                .clipped()
                TrailFaces(
                    walkers: walkers, crowd: crowd, me: me, light: light,
                    face: face)
            }
        }
        .motion(.layout, value: walkers)
        .accessibilityHidden(true)
    }
}

/// Draws the sky, the valley and the path across it.
private struct ValleyPainter {
    let trail: TrailDepth
    let light: TrailLight
    /// How far the lifter has been.
    let mine: Double?
    /// How much of the top the page's words take.
    let words: CGFloat

    private var width: CGFloat { trail.size.width }
    private var height: CGFloat { trail.size.height }
    /// The first band of ground at the horizon; it darkens toward your feet.
    private var meadow: Color { light.near.lit.mix(with: light.edge, by: 0.3) }

    private static let far = [
        Peak(0.02, 0.6, 0.42, 0.5), Peak(0.98, 0.56, 0.5, 0.42), Peak(0.24, 0.72, 0.3, 0.34),
        Peak(0.8, 0.72, 0.34, 0.3),
    ]
    private static let near = [
        Peak(0.1, 0.8, 0.35, 0.4), Peak(0.9, 0.79, 0.4, 0.35),
    ]

    /// The plate, on the horizon and clear of the words at the top: more of
    /// them sinks it further behind the mountains.
    static func sun(over trail: TrailDepth, under words: CGFloat) -> CGRect {
        let radius = min(trail.size.width * 0.23, trail.horizon * 0.33)
        return CGRect(
            x: trail.size.width * 0.6 - radius, y: max(trail.horizon * 0.8 - radius, words), width: radius * 2,
            height: radius * 2)
    }

    func paint(in context: GraphicsContext) {
        let backdrop = CGSize(width: width, height: trail.horizon * 1.16)
        let sun = Self.sun(over: trail, under: words)
        let painter = LandPainter(size: backdrop, light: light, sun: sun)
        painter.sky(in: context)
        painter.mountains(.init(peaks: Self.far, inks: light.far, foot: trail.horizon + 8), in: context)
        painter.haze(foot: trail.horizon + 4, height: trail.horizon * 0.3, opacity: 0.35, in: context)
        painter.mountains(.init(peaks: Self.near, inks: light.near, foot: trail.horizon + 8), in: context)
        ground(in: context)
        var valley = context
        valley.clip(to: Path(CGRect(x: 0, y: trail.horizon + 1, width: width, height: height)))
        painter.sunlight(
            .init(
                center: CGPoint(x: sun.midX, y: trail.horizon), radius: width * 0.62, opacity: light.strength * 1.2,
                flat: 0.55), in: valley)
        path(in: context)
        LandPainter(size: trail.size, light: light, sun: .zero).grain(in: context)
    }

    /// Soft folds of land coming toward you, each a little brighter along its top.
    private func ground(in context: GraphicsContext) {
        let reach = trail.foot - trail.horizon
        for (index, depth) in [0, 0.09, 0.24, 0.47, 0.76].enumerated() {
            let place = CGFloat(index)
            let top = trail.horizon + reach * depth
            let line = { (x: CGFloat) -> CGFloat in
                top + (1 + place * 7) * sin(x / max(width, 1) * (4.6 - place * 0.35) + place * 2.3)
            }
            let color = meadow.mix(with: light.deepGround, by: Double(index) / 4.6)
            context.fill(
                LandPainter.below(trail.size, line),
                with: LandPainter.down(
                    [color.mix(with: light.edge, by: 0.24), color.mix(with: light.edge, by: 0.04), color], from: top,
                    to: top + reach * (0.12 + 0.1 * place)))
        }
    }

    private func path(in context: GraphicsContext) {
        let lead = trail.depth(trail.furthest)
        if trail.furthest > 0 {
            var raised = context
            raised.addFilter(.shadow(color: light.shadow.opacity(0.42), radius: 3.5, y: 3))
            raised.fill(ribbon(from: trail.edge, to: lead, half: 20), with: .color(.white))
        } else {
            context.fill(ribbon(from: trail.edge, to: 0, half: 20), with: .color(.white.opacity(0.38)))
        }
        if let mine, mine > 0 {
            context.fill(ribbon(from: trail.edge, to: trail.depth(mine), half: 9), with: .color(Palette.accent))
        }
        for depth in stride(from: lead + 0.022, to: 0.985, by: 0.021) {
            let point = trail.point(depth)
            let across = 4.4 * trail.scale(depth) + 0.6
            let down = 2.7 * trail.scale(depth) + 0.4
            let dot = CGRect(x: point.x - across, y: point.y - down, width: across * 2, height: down * 2)
            context.fill(Path(ellipseIn: dot), with: .color(.white))
        }
    }

    /// The path between two depths, `half` points either side of its middle at your feet, with a round end.
    private func ribbon(from start: CGFloat, to end: CGFloat, half: CGFloat) -> Path {
        let depths = trail.depths(from: start, to: end)
        func side(_ depth: CGFloat, _ side: CGFloat) -> CGPoint {
            let point = trail.point(depth)
            return CGPoint(x: point.x + side * half * trail.scale(depth), y: point.y)
        }
        let (tip, wide) = (trail.point(end), half * trail.scale(end))
        var path = LandPainter.shape(depths.map { side($0, -1) } + depths.reversed().map { side($0, 1) })
        // Lying on the ground, the round end looks flat. It turns the same way as the path, so the two are one shape.
        let end = (0..<24).map { step -> CGPoint in
            let turn = CGFloat(step) / 12 * .pi
            return CGPoint(x: tip.x + wide * cos(turn), y: tip.y + wide * 0.45 * sin(turn))
        }
        path.addPath(LandPainter.shape(end))
        return path
    }
}

#Preview {
    TrailValley(
        walkers: [.init(id: "a", metres: 3700), .init(id: "b", metres: 10_300), .init(id: "c", metres: 14_800)],
        me: "b", light: .day, covered: 220
    ) { _, size in Circle().fill(Palette.plateRed).frame(width: size, height: size) }
    .ignoresSafeArea()
}
