import SwiftUI

/// The lifter throwing a medicine ball to a friend in front of the plate in
/// the sky, each under a pin with their own face. Until there is a friend the
/// lifter holds the ball, and a pin with a plus stands on the place kept for
/// whoever is next. The lifters and the ball are pictures; the land is the one
/// every scene has. It says nothing to VoiceOver: the words beside it do.
public struct BallPass<Face: View>: View {
    private let isOpen: Bool
    private let light: TrailLight
    private let isOverButton: Bool
    private let settled: Bool
    private let face: (PartnerSide, CGFloat) -> Face
    @State private var thrown = false

    /// - Parameters:
    ///   - isOpen: there is no friend yet.
    ///   - isOverButton: a card's words are over them and its button is on the ground under them.
    ///   - settled: draws the ball already in the air, for a still picture.
    ///   - face: a person's round picture at the size it's given.
    public init(
        isOpen: Bool, light: TrailLight, isOverButton: Bool = false, settled: Bool = false,
        @ViewBuilder face: @escaping (PartnerSide, CGFloat) -> Face
    ) {
        self.isOpen = isOpen
        self.light = light
        self.isOverButton = isOverButton
        self.settled = settled
        self.face = face
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = BallPassShape(size: proxy.size, isOverButton: isOverButton)
            ZStack(alignment: .topLeading) {
                land(shape)
                lifter(.me, in: shape)
                if isOpen {
                    openPlace(in: shape)
                } else {
                    lifter(.friend, in: shape)
                }
                ThrownBall(
                    path: shape.ball, light: light, unit: shape.unit, ground: shape.ground,
                    thrown: isOpen ? 0 : settled || thrown ? 1 : 0)
            }
        }
        .clipped()
        .motion(.layout, value: thrown)
        .onAppear { thrown = true }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func land(_ shape: BallPassShape) -> some View {
        if isOverButton {
            Landscape(
                light: light,
                stage: .init(
                    foot: BallPassShape.buttonFoot, behind: shape.plate.center, radius: shape.plate.width / 2))
        } else {
            Landscape(light: light, plate: shape.plate)
        }
    }

    @ViewBuilder
    private func lifter(_ side: PartnerSide, in shape: BallPassShape) -> some View {
        Partner(side: side, light: light, unit: shape.unit, ground: CGPoint(x: shape.across(side), y: shape.ground))
        TrailPin(light: light, faceSize: shape.faceSize) { face(side, shape.faceSize) }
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
        TrailPin(light: light, faceSize: shape.openFaceSize) { OpenFace(size: shape.openFaceSize) }
            .position(TrailPin<OpenFace>.middle(tip: spot, faceSize: shape.openFaceSize))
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
