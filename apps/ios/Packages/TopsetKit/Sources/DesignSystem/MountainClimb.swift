import SwiftUI

/// Someone on the mountain, by how much of their own plan is done.
public struct Climber: Identifiable, Equatable, Sendable {
    public let id: String
    /// 0 at the foot, 1 at the top.
    public let share: Double

    public init(id: String, share: Double) {
        self.id = id
        self.share = share
    }
}

/// A week of workouts as one climb: a mountain whose top is everyone's own
/// full plan, and each face as far up the path as the sets they have
/// finished. It says nothing to VoiceOver: the words beside it do.
public struct MountainClimb<Face: View>: View {
    /// Where the picture is, which decides what the mountain keeps clear of.
    public enum Place: Equatable, Sendable {
        /// Across the top of a card.
        case card
        /// The whole screen, with a title over the first `words` points and a panel over the last `covered`.
        case screen(covered: CGFloat, words: CGFloat = 0)
    }

    private let climbers: [Climber]
    private let me: String?
    private let light: TrailLight
    private let place: Place
    private let faceSize: CGFloat
    private let face: (Climber, CGFloat) -> Face
    @State private var memo = TrailCrowdMemo<MountainShape>()

    /// - Parameters:
    ///   - me: whose pin has the blue ring, and whose stretch of the path is blue.
    ///   - faceSize: how large a face is at the foot; it is a little smaller at the top.
    ///   - face: a person's round picture, drawn at the size it is given.
    public init(
        climbers: [Climber], me: String?, light: TrailLight, place: Place = .card, faceSize: CGFloat = 30,
        @ViewBuilder face: @escaping (Climber, CGFloat) -> Face
    ) {
        // The highest is drawn first, so nearer faces stand in front.
        self.climbers = climbers.sorted { ($0.share, $0.id) > ($1.share, $1.id) }
        self.me = me
        self.light = light
        self.place = place
        self.faceSize = faceSize
        self.face = face
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = Self.shape(proxy.size, place: place)
            let walkers = climbers.map { TrailWalker(id: $0.id, metres: $0.share) }
            let crowd = memo.crowd(walkers, on: shape) {
                TrailCrowd(walkers, width: shape.size.width) { share in
                    .init(tip: shape.point(share), face: shape.face(faceSize, at: share))
                }
            }
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    MountainPainter(
                        shape: shape, light: light, lead: climbers.first?.share ?? 0,
                        mine: climbers.first { $0.id == me }?.share
                    )
                    .paint(in: context)
                }
                .clipped()
                TrailFaces(
                    walkers: walkers, crowd: crowd, me: me, light: light, sun: MountainPainter.sun(over: shape).midX
                ) { walker, size in
                    face(Climber(id: walker.id, share: walker.metres), size)
                }
            }
        }
        .motion(.layout, value: climbers)
        .accessibilityHidden(true)
    }

    static func shape(_ size: CGSize, place: Place) -> MountainShape {
        switch place {
        case .card: return MountainShape(size: size, top: size.height * 0.24, foot: size.height)
        case .screen(let covered, let words):
            let foot = max(size.height - covered + 20, size.height * 0.55)
            // Tall words push the summit down, never so far that the climb is gone.
            let top = min(max(size.height * 0.28, words + pinRoom), foot - leastClimb)
            return MountainShape(size: size, top: top, foot: foot)
        }
    }

    /// Room over the summit for the face of someone who stands on it.
    private static var pinRoom: CGFloat { 72 }
    private static var leastClimb: CGFloat { 140 }
}

#Preview {
    VStack(spacing: Space.s4) {
        ForEach(TrailLight.allCases, id: \.self) { light in
            MountainClimb(
                climbers: [.init(id: "a", share: 0.38), .init(id: "b", share: 0.6)], me: "b", light: light
            ) { _, size in Circle().fill(Palette.plateRed).frame(width: size, height: size) }
            .frame(height: 150)
        }
    }
}
