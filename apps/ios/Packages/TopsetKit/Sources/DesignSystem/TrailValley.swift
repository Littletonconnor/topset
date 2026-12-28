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
    private let way: TrailWay
    private let face: (TrailWalker, CGFloat) -> Face
    @State private var memo = TrailCrowdMemo<TrailDepth>()

    /// - Parameters:
    ///   - words: points at the top that words take, so the sun stands under them, never behind.
    ///   - way: what stands along the path, when everyone doesn't simply start at its foot.
    ///   - face: a person's round picture, drawn at the size it is given.
    public init(
        walkers: [TrailWalker], me: String?, light: TrailLight, covered: CGFloat, words: CGFloat = 0,
        way: TrailWay = TrailWay(),
        @ViewBuilder face: @escaping (TrailWalker, CGFloat) -> Face
    ) {
        // The furthest is drawn first, so nearer faces stand in front.
        self.walkers = walkers.sorted { ($0.metres, $0.id) > ($1.metres, $1.id) }
        self.me = me
        self.light = light
        self.covered = covered
        self.words = words
        self.way = way
        self.face = face
    }

    public var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let trail = TrailDepth(
                size: size, horizon: size.height * 0.33, foot: TrailDepth.foot(height: size.height, covered: covered),
                furthest: way.reached ?? walkers.first?.metres ?? 0, finish: way.finish, most: way.most)
            let crowd = memo.crowd(walkers, on: trail) {
                TrailCrowd(walkers, width: size.width) { metres in
                    let depth = trail.depth(metres)
                    return .init(tip: trail.point(depth), face: trail.face(50, at: depth))
                }
            }
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    ValleyPainter(trail: trail, light: light, words: words).land(in: context)
                }
                ValleyRoad(
                    trail: trail, light: light, way: way, furthest: trail.furthest,
                    mine: walkers.first { $0.id == me }?.metres ?? -1
                )
                .clipped()
                if let mark = way.marks.first, let note = way.note {
                    let spot = trail.point(trail.depth(mark))
                    Text(verbatim: note)
                        .font(.topsetFootnote.weight(.semibold))
                        .inFixedShape()
                        .onGround(light)
                        .frame(width: size.width, alignment: .leading)
                        .offset(x: spot.x + 30 * trail.scale(trail.depth(mark)) + 6)
                        .position(x: size.width / 2, y: spot.y)
                }
                TrailFaces(
                    walkers: walkers, crowd: crowd, me: me, light: light,
                    face: face)
                if way.hasBaton {
                    let depth = trail.depth(trail.furthest)
                    let near = 0.6 + 0.4 * trail.scale(depth)
                    BatonMark(length: 34 * near)
                        .position(x: trail.point(depth).x + 27 * near, y: trail.point(depth).y - 22 * near)
                        .zIndex(1000)
                }
            }
        }
        .motion(.layout, value: walkers)
        .accessibilityHidden(true)
    }
}

#Preview {
    TrailValley(
        walkers: [.init(id: "a", metres: 3700), .init(id: "b", metres: 10_300), .init(id: "c", metres: 14_800)],
        me: "b", light: .day, covered: 220
    ) { _, size in Circle().fill(Palette.plateRed).frame(width: size, height: size) }
    .ignoresSafeArea()
}
