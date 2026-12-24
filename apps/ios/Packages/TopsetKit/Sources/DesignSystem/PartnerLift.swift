import SwiftUI

/// Two people pressing one long bar in front of the plate in the sky, each
/// with their own face and their own plates on their end. Until there is a
/// friend their place is an outline with a plus, and that end of the bar
/// hangs, waiting for someone to take it. They press it up as the picture
/// appears. It says nothing to VoiceOver: the words beside it do.
public struct PartnerLift<Face: View>: View {
    private let friend: PlateColor?
    private let light: TrailLight
    private let settled: Bool
    private let face: (PartnerSide, CGFloat) -> Face
    @State private var pressed = false

    /// - Parameters:
    ///   - friend: the color of the person beside the lifter; nil keeps their place open.
    ///   - settled: draws the bar already up, for a still picture.
    ///   - face: a person's round picture at the size it's given.
    public init(
        friend: PlateColor?, light: TrailLight, settled: Bool = false,
        @ViewBuilder face: @escaping (PartnerSide, CGFloat) -> Face
    ) {
        self.friend = friend
        self.light = light
        self.settled = settled
        self.face = face
    }

    public var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                // Only the people move, so the land is drawn once.
                Landscape(
                    light: light, layout: LiftSceneLayout(size: proxy.size, across: 0.5), leading: .hills)
                PressedBar(
                    size: proxy.size, friend: friend, light: light, lift: settled || pressed ? 1 : 0, face: face)
            }
        }
        .clipped()
        .motion(.layout, value: pressed)
        .onAppear { pressed = true }
        .accessibilityHidden(true)
    }
}

/// The people and the bar, part of the way up.
private struct PressedBar<Face: View>: View, Animatable {
    let size: CGSize
    let friend: PlateColor?
    let light: TrailLight
    var lift: Double
    let face: (PartnerSide, CGFloat) -> Face

    var animatableData: Double {
        get { lift }
        set { lift = newValue }
    }

    var body: some View {
        let shape = PartnerLiftShape(size: size, isOpen: friend == nil, lift: lift)
        ZStack(alignment: .topLeading) {
            Canvas { context, _ in
                PartnerLiftPainter(shape: shape, light: light, friend: friend).paint(in: context)
            }
            face(.me, shape.faceSize)
                .ringed(shape)
                .position(shape.lifter(.me).face)
            Group {
                if friend == nil {
                    OpenPlace(size: shape.faceSize)
                } else {
                    face(.friend, shape.faceSize)
                }
            }
            .ringed(shape)
            .position(shape.lifter(.friend).face)
        }
    }
}

/// A place for whoever is next.
private struct OpenPlace: View {
    let size: CGFloat

    var body: some View {
        Image(systemName: "plus")
            .font(.topsetTitle3)
            .inFixedShape()
            .foregroundStyle(Palette.accent)
            .frame(width: size, height: size)
            .overlay {
                Circle().strokeBorder(Palette.accent, style: StrokeStyle(lineWidth: 2.4, dash: [5, 4]))
            }
    }
}

extension View {
    /// The white ring round a face, so it stands off the arms and the sky.
    fileprivate func ringed(_ shape: PartnerLiftShape) -> some View {
        padding(2.5 * shape.unit).background(.white, in: .circle)
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        ForEach(TrailLight.allCases, id: \.self) { light in
            PartnerLift(friend: light == .day ? nil : .red, light: light) { person, size in
                Circle().fill(person == .me ? Palette.plateBlue : Palette.plateRed).frame(width: size, height: size)
            }
            .frame(height: 150)
            .clipShape(.rect(cornerRadius: Radius.xl))
        }
    }
    .padding()
    .background(Palette.bg)
}
