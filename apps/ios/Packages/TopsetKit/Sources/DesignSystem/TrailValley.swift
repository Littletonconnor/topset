import SwiftUI

/// The whole screen of the trail: a valley in the light of the hour, one
/// path to the horizon, everyone's face where their week has taken them, and
/// the lifter's own stretch in blue. It fills its frame and keeps clear of
/// `covered` points at the bottom, where a panel floats.
public struct TrailValley<Face: View>: View {
    private let walkers: [TrailWalker]
    /// Whose stretch of the path is blue.
    private let me: String?
    private let light: TrailLight
    private let covered: CGFloat
    /// A cheer waiting up the trail: whose it is, and where.
    private let flag: TrailWalker?
    private let face: (TrailWalker, CGFloat) -> Face
    @State private var memo = TrailCrowdMemo<TrailDepth>()

    /// - Parameter face: a person's round picture, drawn at the size it is given.
    public init(
        walkers: [TrailWalker], me: String?, light: TrailLight, covered: CGFloat, flag: TrailWalker? = nil,
        @ViewBuilder face: @escaping (TrailWalker, CGFloat) -> Face
    ) {
        // The furthest is drawn first, so nearer faces stand in front.
        self.walkers = walkers.sorted { ($0.metres, $0.id) > ($1.metres, $1.id) }
        self.me = me
        self.light = light
        self.covered = covered
        self.flag = flag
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
                    ValleyPainter(trail: trail, light: light, mine: walkers.first { $0.id == me }?.metres)
                        .paint(in: context)
                }
                if let flag {
                    let depth = trail.depth(flag.metres)
                    let point = trail.point(depth)
                    TrailFlag { face(flag, 28) }
                        .position(
                            x: point.x + TrailFlag<Face>.size.width / 2, y: point.y - TrailFlag<Face>.size.height / 2)
                }
                TrailFaces(walkers: walkers, crowd: crowd, face: face)
            }
        }
        .motion(.layout, value: walkers)
        .accessibilityHidden(true)
    }
}

/// A friend's cheer on the trail: their face on a flag, its pole standing on the path.
private struct TrailFlag<Face: View>: View {
    static var size: CGSize { CGSize(width: 46, height: 62) }

    @ViewBuilder let face: Face

    var body: some View {
        face
            .padding(3)
            .frame(width: 42)
            .background(
                Palette.accent,
                in: .rect(topLeadingRadius: 0, bottomLeadingRadius: 0, bottomTrailingRadius: 17, topTrailingRadius: 17)
            )
            .padding(.leading, 4)
            .frame(width: Self.size.width, height: Self.size.height, alignment: .topLeading)
            .background(alignment: .leading) { Capsule().fill(.white).frame(width: 4) }
            .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
    }
}

/// Draws the sky, the valley, the path and its trees.
private struct ValleyPainter {
    let trail: TrailDepth
    let light: TrailLight
    /// How far the lifter has been.
    let mine: Double?

    private var width: CGFloat { trail.size.width }
    private var height: CGFloat { trail.size.height }

    func paint(in context: GraphicsContext) {
        sky(in: context)
        hills(in: context)
        ground(in: context)
        path(in: context)
        trees(in: context)
    }

    private func sky(in context: GraphicsContext) {
        context.fill(
            Path(CGRect(x: 0, y: 0, width: width, height: trail.horizon + 20)),
            with: .linearGradient(
                Gradient(colors: light.sky), startPoint: .zero, endPoint: CGPoint(x: 0, y: trail.horizon)))
        if light == .night {
            let stars: [(CGFloat, CGFloat)] = [(0.1, 0.5), (0.33, 0.62), (0.48, 0.44), (0.72, 0.56), (0.9, 0.4)]
            for (x, y) in stars {
                let star = CGRect(x: width * x, y: trail.horizon * y, width: 2.6, height: 2.6)
                context.fill(Path(ellipseIn: star), with: .color(.white.opacity(0.75)))
            }
        }
        let sun = CGRect(x: width * 0.24 - 27, y: trail.horizon - 93, width: 54, height: 54)
        context.fill(Path(ellipseIn: sun), with: .color(light.sun))
    }

    private func hills(in context: GraphicsContext) {
        let ridges: [(base: CGFloat, swell: CGFloat, waves: CGFloat)] = [(74, 30, 6.9), (38, 18, 11.9)]
        for (index, ridge) in ridges.enumerated() {
            let place = CGFloat(index)
            let line = below { x in
                let turn: CGFloat = x / max(width, 1)
                let hill: CGFloat = ridge.swell * sin(turn * ridge.waves + place * 2.4 + 2.2)
                let bump: CGFloat = 9 * sin(turn * 19 + place)
                return trail.horizon + 6 - ridge.base - hill - bump
            }
            context.fill(line, with: .color(light.hills[index]))
        }
    }

    private func ground(in context: GraphicsContext) {
        context.fill(
            Path(CGRect(x: 0, y: trail.horizon, width: width, height: height - trail.horizon)),
            with: .linearGradient(
                Gradient(colors: light.ground), startPoint: CGPoint(x: 0, y: trail.horizon),
                endPoint: CGPoint(x: 0, y: trail.horizon + (height - trail.horizon) * 0.6)))
        let rolls: [(depth: CGFloat, swell: CGFloat)] = [(0.12, 5), (0.27, 9), (0.48, 14), (0.74, 20)]
        for (index, roll) in rolls.enumerated() {
            let top = trail.horizon + (trail.foot - trail.horizon) * roll.depth
            let line = below { x in top + roll.swell * sin(x / max(width, 1) * 5.2 + CGFloat(index) * 2.1) }
            context.fill(line, with: .color(.black.opacity(0.05)))
        }
    }

    private func path(in context: GraphicsContext) {
        context.fill(ribbon(from: -0.3, to: 0.99, half: 21), with: .color(.white.opacity(0.38)))
        let lead = trail.depth(trail.furthest)
        if trail.furthest > 0 {
            context.fill(ribbon(from: -0.3, to: lead, half: 21), with: .color(.white))
        }
        if let mine, mine > 0 {
            context.fill(ribbon(from: -0.3, to: trail.depth(mine), half: 6), with: .color(Palette.accent))
        }
        for depth in stride(from: lead + 0.02, to: 0.985, by: 0.021) {
            let point = trail.point(depth)
            let scale = trail.scale(depth)
            let dot = CGRect(
                x: point.x - 3.4 * scale, y: point.y - 2.2 * scale, width: 6.8 * scale, height: 4.4 * scale)
            context.fill(Path(ellipseIn: dot), with: .color(.white))
        }
    }

    /// The path between two depths, `half` points either side of its middle at your feet.
    private func ribbon(from start: CGFloat, to end: CGFloat, half: CGFloat) -> Path {
        let depths = trail.depths(from: start, to: end)
        let left = depths.map { depth -> CGPoint in
            let point = trail.point(depth)
            return CGPoint(x: point.x - half * trail.scale(depth), y: point.y)
        }
        let right = depths.reversed().map { depth -> CGPoint in
            let point = trail.point(depth)
            return CGPoint(x: point.x + half * trail.scale(depth), y: point.y)
        }
        return Path { path in
            path.addLines(left + right)
            path.closeSubpath()
        }
    }

    private func trees(in context: GraphicsContext) {
        let planted: [(depth: CGFloat, aside: CGFloat, size: CGFloat)] = [
            (0.80, 340, 1.1), (0.74, -300, 1.2), (0.70, 280, 1.2), (0.62, -230, 1.3), (0.55, 205, 1), (0.50, -190, 1.1),
            (0.42, 190, 1.2), (0.36, -140, 0.9), (0.33, -170, 1.2), (0.20, -165, 1), (0.16, 142, 0.9), (0.10, 165, 1.2),
            (0.02, -150, 1.1),
        ]
        for tree in planted {
            let near = trail.scale(tree.depth)
            let unit = near * tree.size * 1.25
            let foot = CGPoint(
                x: width / 2 + tree.aside * (0.55 + 0.45 * near) * width / 402, y: trail.point(tree.depth).y)
            context.fill(Self.tree(at: foot, unit: unit), with: .color(light.trees.opacity(0.55 + 0.45 * near)))
        }
    }

    private static func tree(at foot: CGPoint, unit: CGFloat) -> Path {
        let outline: [(CGFloat, CGFloat)] = [(0, -44), (15, -16), (8, -16), (17, 1), (-17, 1), (-8, -16), (-15, -16)]
        return Path { path in
            path.addLines(outline.map { CGPoint(x: foot.x + $0.0 * unit, y: foot.y + $0.1 * unit) })
            path.closeSubpath()
        }
    }

    /// Everything under a line across the picture.
    private func below(_ line: (CGFloat) -> CGFloat) -> Path {
        Path { path in
            path.move(to: CGPoint(x: 0, y: height))
            for x in stride(from: 0, through: width + 8, by: 8) { path.addLine(to: CGPoint(x: x, y: line(x))) }
            path.addLine(to: CGPoint(x: width + 8, y: height))
            path.closeSubpath()
        }
    }
}

#Preview {
    TrailValley(
        walkers: [.init(id: "a", metres: 3700), .init(id: "b", metres: 10_300), .init(id: "c", metres: 14_800)],
        me: "b", light: .day, covered: 220
    ) { _, size in Circle().fill(Palette.plateRed).frame(width: size, height: size) }
    .ignoresSafeArea()
}
