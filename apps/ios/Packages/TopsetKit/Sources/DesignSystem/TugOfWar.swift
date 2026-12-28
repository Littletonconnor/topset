import SwiftUI

/// A tug of war in front of the plate in the sky: everyone on their side of
/// one rope, which has moved toward whoever is ahead. Each stands under a pin
/// with their own face. It says nothing to VoiceOver: the words beside it do.
public struct TugOfWar<Face: View>: View {
    private let left: [String]
    private let right: [String]
    private let pull: Double
    private let me: String?
    private let light: TrailLight
    private let place: PicturePlace
    private let face: (String, CGFloat) -> Face
    /// Everyone pulls.
    @State private var appeared = false
    @Environment(\.isSettled) private var isSettled

    /// - Parameters:
    ///   - left: who pulls to the left, by id, the nearest to the middle first.
    ///   - pull: from -1, all the way to the left, to 1.
    ///   - me: whose pin has the blue ring.
    ///   - face: a person's round picture at the size it's given.
    public init(
        left: [String], right: [String], pull: Double, me: String?, light: TrailLight, place: PicturePlace = .card,
        @ViewBuilder face: @escaping (String, CGFloat) -> Face
    ) {
        self.left = left
        self.right = right
        self.pull = pull
        self.me = me
        self.light = light
        self.place = place
        self.face = face
    }

    /// 0 while the rope hangs a little, 1 for a tight one.
    private var taut: Double { appeared || isSettled ? 1 : 0 }

    public var body: some View {
        GeometryReader { proxy in
            let shape = TugShape(
                left: left.count, right: right.count, room: PictureRoom(proxy.size, place: place))
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    FieldPainter(size: size, light: light, horizon: shape.horizon, sun: shape.sun).paint(in: context)
                    TugPainter(shape: shape, light: light).line(in: context)
                    LandPainter(size: size, light: light, sun: .zero).grain(in: context)
                }
                TugSkids(shape: shape, light: light, moved: shape.moved(pull))
                ZStack(alignment: .topLeading) {
                    Canvas { context, _ in TugPainter(shape: shape, light: light).tails(in: context) }
                    people(in: shape)
                    TugRope(shape: shape, light: light, taut: taut)
                    pins(in: shape)
                }
                .offset(x: shape.moved(pull))
            }
        }
        .clipped()
        .motion(.layout, value: pull)
        .motion(.weight, value: taut)
        .onAppear { appeared = true }
        .accessibilityHidden(true)
    }

    private func side(_ side: PartnerSide) -> [String] { side == .me ? left : right }

    private func people(in shape: TugShape) -> some View {
        ForEach(PartnerSide.allCases, id: \.self) { side in
            // The furthest back is drawn first, so nearer lifters stand in front.
            ForEach(Array(self.side(side).enumerated()).reversed(), id: \.element) { index, _ in
                Partner(
                    side: side, light: light, unit: shape.unit, ground: shape.feet(side, index), lean: TugShape.lean)
            }
        }
    }

    private func pins(in shape: TugShape) -> some View {
        ForEach(PartnerSide.allCases, id: \.self) { side in
            ForEach(Array(self.side(side).enumerated()).reversed(), id: \.element) { index, id in
                let head = Partner.head(
                    side, ground: shape.feet(side, index), unit: shape.unit, lean: TugShape.lean)
                TrailPin(light: light, faceSize: shape.faceSize, mine: id == me) { face(id, shape.faceSize) }
                    .position(TrailPin<Face>.middle(tip: head, faceSize: shape.faceSize))
            }
        }
    }
}

/// The marks under everyone's feet, part of the way to where the rope has taken them.
private struct TugSkids: View, Animatable {
    let shape: TugShape
    let light: TrailLight
    var moved: CGFloat

    var animatableData: CGFloat {
        get { moved }
        set { moved = newValue }
    }

    var body: some View {
        Canvas { context, _ in TugPainter(shape: shape, light: light).skids(moved: moved, in: context) }
    }
}

/// The rope in everyone's hands as it tightens.
private struct TugRope: View, Animatable {
    let shape: TugShape
    let light: TrailLight
    var taut: Double

    var animatableData: Double {
        get { taut }
        set { taut = newValue }
    }

    var body: some View {
        Canvas { context, _ in TugPainter(shape: shape, light: light).rope(taut: taut, in: context) }
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        TugOfWar(left: ["a"], right: ["b"], pull: -0.75, me: "a", light: .day) { id, size in
            Circle().fill(id == "a" ? Palette.plateBlue : Palette.plateRed).frame(width: size, height: size)
        }
        .frame(height: 150)
        TugOfWar(
            left: ["a", "b"], right: ["c", "d", "e"], pull: 0.7, me: "a", light: .dusk,
            place: .screen(covered: 180, words: 60)
        ) { _, size in Circle().fill(Palette.plateRed).frame(width: size, height: size) }
    }
}
