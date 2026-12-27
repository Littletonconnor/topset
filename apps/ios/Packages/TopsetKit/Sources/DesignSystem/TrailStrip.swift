import SwiftUI

/// Someone on the trail, as far along as they have walked and run.
public struct TrailWalker: Identifiable, Equatable, Sendable {
    public let id: String
    public let metres: Double

    public init(id: String, metres: Double) {
        self.id = id
        self.metres = metres
    }
}

/// The week's trail from the side: a path over a hill in the light of the
/// hour, and everyone's face as far along as they have walked and run since
/// Monday. The words over it are the caller's, set in `TrailLight`'s ink. It
/// says nothing to VoiceOver: the words beside it do.
public struct TrailStrip<Face: View>: View {
    private let walkers: [TrailWalker]
    private let me: String?
    private let light: TrailLight
    private let faceSize: CGFloat
    private let place: PicturePlace
    private let way: TrailWay
    private let face: (TrailWalker) -> Face
    @State private var memo = TrailCrowdMemo<TrailShape>()

    /// - Parameters:
    ///   - me: whose pin has the blue ring, and whose stretch of the path is blue.
    ///   - faceSize: the size `face` draws itself.
    ///   - place: `.underWords` keeps the sky above it all for a card's words.
    ///   - way: what stands along the path, when everyone doesn't simply start at its foot.
    ///   - face: a person's round picture.
    public init(
        walkers: [TrailWalker], me: String? = nil, light: TrailLight, faceSize: CGFloat,
        place: PicturePlace = .card, way: TrailWay = TrailWay(), @ViewBuilder face: @escaping (TrailWalker) -> Face
    ) {
        // The furthest is drawn first, so nearer faces stand in front.
        self.walkers = walkers.sorted { ($0.metres, $0.id) > ($1.metres, $1.id) }
        self.me = me
        self.light = light
        self.faceSize = faceSize
        self.place = place
        self.way = way
        self.face = face
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = TrailShape(
                room: PictureRoom(proxy.size, place: place), furthest: way.reached ?? walkers.first?.metres ?? 0,
                faceSize: faceSize, finish: way.finish)
            let crowd = memo.crowd(walkers, on: shape) {
                TrailCrowd(walkers, width: shape.size.width) { metres in
                    let across = shape.across(metres)
                    return .init(tip: CGPoint(x: across, y: shape.path(at: across) - 1), face: faceSize)
                }
            }
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    TrailPainter(
                        shape: shape, light: light, mine: walkers.first { $0.id == me }?.metres, way: way
                    )
                    .paint(in: context)
                }
                .clipped()
                TrailFaces(walkers: walkers, crowd: crowd, me: me, light: light) { walker, _ in
                    face(walker)
                }
                if way.hasBaton {
                    let across = shape.across(shape.furthest)
                    BatonMark(length: 22)
                        .position(x: across + 17, y: shape.path(at: across) - 14)
                        .zIndex(1000)
                }
            }
        }
        .motion(.layout, value: walkers)
        .accessibilityHidden(true)
    }
}

/// Draws the scenery and the path.
private struct TrailPainter {
    let shape: TrailShape
    let light: TrailLight
    /// How far the lifter has been.
    let mine: Double?
    let way: TrailWay

    private var width: CGFloat { shape.size.width }

    private static let mountains = [Peak(0.1, 0.52, 0.5, 0.5), Peak(0.4, 0.5, 0.5, 0.55), Peak(1.02, 0.5, 0.5, 0.5)]

    func paint(in context: GraphicsContext) {
        let painter = LandPainter(size: shape.size, light: light, sun: shape.sun)
        painter.sky(in: context)
        painter.mountains(.init(peaks: Self.mountains, inks: light.far, foot: shape.size.height), in: context)
        painter.haze(
            foot: shape.size.height * 0.95, height: shape.size.height * 0.5, opacity: 0.55, in: context)
        let hill = stride(from: -4, through: width + 8, by: 4).map { CGPoint(x: $0, y: shape.path(at: $0)) }
        HillPainter(size: shape.size, light: light, sun: shape.sun, hasFolds: true).paint(under: hill, in: context)
        path(in: context)
        marks(in: context)
        painter.grain(in: context)
    }

    /// Solid as far as anyone has been, dotted beyond, with the lifter's own stretch in blue.
    private func path(in context: GraphicsContext) {
        let furthest = shape.furthest > 0 ? shape.across(shape.furthest) : -6
        let ahead = StrokeStyle(lineWidth: 3.2, lineCap: .round, dash: [0.1, 8.4])
        context.stroke(
            line(from: furthest + 7, to: way.dotsEnd(past: shape.furthest).map(shape.across) ?? width + 10),
            with: .color(.white), style: ahead)
        guard shape.furthest > 0 else { return }
        let round = { (line: CGFloat) in StrokeStyle(lineWidth: line, lineCap: .round, lineJoin: .round) }
        var raised = context
        raised.addFilter(.shadow(color: light.shadow.opacity(0.42), radius: 2, y: 2))
        raised.stroke(line(from: -6, to: furthest), with: .color(.white), style: round(6.6))
        guard let mine, mine > way.mineFrom else { return }
        let start = way.mineFrom > 0 ? shape.across(way.mineFrom) : -6
        context.stroke(line(from: start, to: shape.across(mine)), with: .color(Palette.accent), style: round(3.5))
    }

    private func marks(in context: GraphicsContext) {
        func point(_ metres: Double) -> CGPoint {
            let across = shape.across(metres)
            return CGPoint(x: across, y: shape.path(at: across))
        }
        for mark in way.marks { WayMark(light: light).paint(at: point(mark), radius: 6, flat: 1, in: context) }
        if let finish = way.finish { FlagPainter(height: 30, light: light).paint(at: point(finish), in: context) }
    }

    private func line(from start: CGFloat, to end: CGFloat) -> Path {
        LandPainter.along(from: start, to: end) { shape.path(at: $0) }
    }
}

extension View {
    /// Words over the trail, in the ink its sky needs.
    public func trailInk(_ light: TrailLight) -> some View { foregroundStyle(light.ink) }
}

#Preview {
    VStack(spacing: Space.s4) {
        ForEach(TrailLight.allCases, id: \.self) { light in
            TrailStrip(
                walkers: [
                    .init(id: "a", metres: 3700), .init(id: "b", metres: 14_800), .init(id: "c", metres: 14_800),
                ],
                me: "b", light: light, faceSize: 36
            ) { _ in Circle().fill(Palette.plateRed).frame(width: 36, height: 36) }
            .frame(height: 150)
        }
    }
}
