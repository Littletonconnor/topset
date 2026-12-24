import SwiftUI

/// The lifter throwing a medicine ball to a friend in front of the plate in
/// the sky, each under a pin with their own face. Until there is a friend the
/// lifter holds the ball, and a pin with a plus stands on the place kept for
/// whoever is next. It says nothing to VoiceOver: the words beside it do.
public struct BallPass<Face: View>: View {
    private let isOpen: Bool
    private let light: TrailLight
    private let settled: Bool
    private let face: (PartnerSide, CGFloat) -> Face
    @State private var thrown = false

    /// - Parameters:
    ///   - isOpen: there is no friend yet.
    ///   - settled: draws the ball already in the air, for a still picture.
    ///   - face: a person's round picture at the size it's given.
    public init(
        isOpen: Bool, light: TrailLight, settled: Bool = false,
        @ViewBuilder face: @escaping (PartnerSide, CGFloat) -> Face
    ) {
        self.isOpen = isOpen
        self.light = light
        self.settled = settled
        self.face = face
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = BallPassShape(size: proxy.size)
            ZStack(alignment: .topLeading) {
                land
                lifter(.me, in: shape)
                if isOpen {
                    openPlace(in: shape)
                } else {
                    lifter(.friend, in: shape)
                }
                ThrownBall(shape: shape, light: light, thrown: isOpen ? 0 : settled || thrown ? 1 : 0)
            }
        }
        .clipped()
        .motion(.layout, value: thrown)
        .onAppear { thrown = true }
        .accessibilityHidden(true)
    }

    /// Wider than any phone needs, so its middle fills the picture and the
    /// ground stays under the lifters' feet.
    private var land: some View {
        Color.clear.overlay(alignment: .bottom) { light.picture("land").resizable().scaledToFill() }
    }

    @ViewBuilder
    private func lifter(_ side: PartnerSide, in shape: BallPassShape) -> some View {
        light.picture(side == .me ? "me" : "friend")
            .resizable()
            .frame(
                width: BallPassShape.figure.width * shape.unit, height: BallPassShape.figure.height * shape.unit
            )
            .position(shape.figure(side))
        TrailPin(light: light, faceSize: shape.faceSize, sunOnRight: side == .me) { face(side, shape.faceSize) }
            .position(TrailPin<Face>.middle(tip: shape.head(side), faceSize: shape.faceSize))
    }

    @ViewBuilder
    private func openPlace(in shape: BallPassShape) -> some View {
        let spot = shape.spot
        ForEach([1, 0.48] as [CGFloat], id: \.self) { share in
            Ellipse()
                .fill(.white.opacity(share == 1 ? 0.25 : 0.8))
                .frame(width: 42 * shape.unit * share, height: 9.2 * shape.unit * share)
                .position(x: spot.x, y: spot.y + shape.unit)
        }
        TrailPin(light: light, faceSize: shape.openFaceSize, sunOnRight: false) { OpenFace(size: shape.openFaceSize) }
            .position(TrailPin<OpenFace>.middle(tip: spot, faceSize: shape.openFaceSize))
    }
}

/// The ball part of the way through its throw, with its dotted path behind it.
private struct ThrownBall: View, Animatable {
    let shape: BallPassShape
    let light: TrailLight
    var thrown: Double

    var animatableData: Double {
        get { thrown }
        set { thrown = newValue }
    }

    var body: some View {
        ForEach(Array(shape.trail(thrown: thrown).enumerated()), id: \.offset) { _, dot in
            Circle().fill(.white).frame(width: 2.6 * shape.unit, height: 2.6 * shape.unit).position(dot)
        }
        light.picture("ball")
            .resizable()
            .frame(width: BallPassShape.ball * shape.unit, height: BallPassShape.ball * shape.unit)
            .position(shape.ball(thrown: thrown))
    }
}

/// A place for whoever is next.
private struct OpenFace: View {
    let size: CGFloat

    var body: some View {
        Image(systemName: "plus")
            .font(.topsetTitle3)
            .inFixedShape()
            .foregroundStyle(Palette.accent)
            .frame(width: size, height: size)
            .overlay {
                Circle().strokeBorder(Palette.accent, style: StrokeStyle(lineWidth: 2.6, dash: [5.5, 4.5]))
            }
    }
}

extension TrailLight {
    /// One part of the picture in this light.
    fileprivate func picture(_ part: String) -> Image {
        let time =
            switch self {
            case .day: "day"
            case .dusk: "dusk"
            case .night: "night"
            }
        return Image("pass-\(part)-\(time)", bundle: .module).interpolation(.high)
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        ForEach(TrailLight.allCases, id: \.self) { light in
            BallPass(isOpen: light == .day, light: light) { person, size in
                Circle().fill(person == .me ? Palette.plateBlue : Palette.plateRed).frame(width: size, height: size)
            }
            .frame(height: 170)
            .clipShape(.rect(cornerRadius: Radius.xl))
        }
    }
    .padding()
    .background(Palette.bg)
}
