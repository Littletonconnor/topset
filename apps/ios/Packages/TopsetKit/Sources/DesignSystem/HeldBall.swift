import SwiftUI

/// Whoever has the medicine ball, holding it in front of the plate in the sky,
/// with everyone else's face out on the land. With someone picked to catch it
/// they stand across from each other and the ball is on its way. It says
/// nothing to VoiceOver: the words beside it do.
public struct HeldBall<Face: View>: View {
    private let holder: String
    private let others: [String]
    private let catcher: String?
    private let me: String?
    private let light: TrailLight
    private let place: PicturePlace
    private let face: (String, CGFloat) -> Face

    /// - Parameters:
    ///   - holder: who has the ball. The lifter faces right, and a friend left.
    ///   - others: everyone else in it.
    ///   - catcher: whom the holder is throwing to; nil while they hold on to it.
    ///   - me: whose pin has the blue ring.
    ///   - face: a person's round picture at the size it's given.
    public init(
        holder: String, others: [String], catcher: String? = nil, me: String?, light: TrailLight,
        place: PicturePlace = .card, @ViewBuilder face: @escaping (String, CGFloat) -> Face
    ) {
        self.holder = holder
        self.others = others.filter { $0 != catcher && $0 != holder }
        self.catcher = catcher
        self.me = me
        self.light = light
        self.place = place
        self.face = face
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = HeldBallShape(room: PictureRoom(proxy.size, place: place), hasCatcher: catcher != nil)
            let side: PartnerSide = catcher != nil || holder == me ? .me : .friend
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    FieldPainter(size: size, light: light, horizon: shape.horizon, sun: shape.sun).paint(in: context)
                    LandPainter(size: size, light: light, sun: .zero).grain(in: context)
                }
                ForEach(Array(others.enumerated()), id: \.element) { index, id in
                    let spot = shape.place(index)
                    pin(id, at: spot.tip, size: spot.face)
                }
                lifter(holder, side, on: shape)
                if let catcher { lifter(catcher, .friend, on: shape) }
                ball(from: side, on: shape)
            }
        }
        .clipped()
        .motion(.layout, value: holder)
        .motion(.layout, value: catcher)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func lifter(_ id: String, _ side: PartnerSide, on shape: HeldBallShape) -> some View {
        let feet = shape.feet(side)
        Partner(side: side, light: light, unit: shape.unit, ground: feet)
        pin(id, at: Partner.head(side, ground: feet, unit: shape.unit), size: shape.faceSize)
    }

    private func pin(_ id: String, at tip: CGPoint, size: CGFloat) -> some View {
        TrailPin(light: light, faceSize: size, mine: id == me) { face(id, size) }
            .position(TrailPin<Face>.middle(tip: tip, faceSize: size))
    }

    @ViewBuilder
    private func ball(from side: PartnerSide, on shape: HeldBallShape) -> some View {
        let isThrown = catcher != nil
        if isThrown {
            ForEach(Array(shape.trail(thrown: 1).enumerated()), id: \.offset) { _, dot in
                Circle().fill(.white).frame(width: 3 * shape.unit, height: 3 * shape.unit).position(dot)
            }
        }
        light.pass("ball")
            .resizable()
            .frame(width: BallPassShape.ball * shape.unit, height: BallPassShape.ball * shape.unit)
            .position(isThrown ? shape.ball(thrown: 1) : shape.hands(side))
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        ForEach([PicturePlace.card, .screen(covered: 180, words: 60)], id: \.self) { place in
            HeldBall(holder: "a", others: ["b", "c", "d"], me: "a", light: .day, place: place) { _, size in
                Circle().fill(Palette.plateRed).frame(width: size, height: size)
            }
            .frame(maxHeight: place == .card ? 150 : .infinity)
        }
    }
}
