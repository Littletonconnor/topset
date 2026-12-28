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
                faceSize: faceSize, finish: way.finish, most: way.most)
            let crowd = memo.crowd(walkers, on: shape) {
                TrailCrowd(walkers, width: shape.size.width) { metres in
                    let across = shape.across(metres)
                    return .init(tip: CGPoint(x: across, y: shape.path(at: across) - 1), face: faceSize)
                }
            }
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in TrailPainter(shape: shape, light: light, way: way).land(in: context) }
                    .clipped()
                // Your stretch of the path fills up to your face as it opens.
                Arriving { progress in
                    StripRoad(
                        shape: shape, light: light, way: way, furthest: shape.furthest,
                        mine: walkers.first { $0.id == me }.map { $0.metres * min(1, progress) } ?? -1)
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
