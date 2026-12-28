import SwiftUI

/// The land on a picture a lifter sends: the same sunset scene a link shows, at the height the words leave it, with its
/// ground running on under whatever is listed below. It says nothing to VoiceOver: the words do.
public struct ShareLand: View {
    private let scene: LinkScene
    private let height: CGFloat

    public nonisolated static let light = TrailLight.dusk
    /// Every shared picture is this wide, in points; drawn at 3×, so 1080.
    public nonisolated static let width: CGFloat = 360
    /// Under the scene, where its ground ends.
    public static var ground: Color { light.deepGround }
    /// The lifters stand larger than on a card, so the floor is laid out small and scaled up.
    private static let scale: CGFloat = 1.42

    public init(_ scene: LinkScene, height: CGFloat) {
        self.scene = scene
        self.height = height
    }

    public var body: some View {
        picture.frame(width: Self.width, height: drawn).clipped()
            .frame(height: height, alignment: .bottom)
            .background(Self.light.sky[0])
    }

    /// Stretched much taller, the mountains would hide the plate in the sky, so a story has more open sky instead.
    private var drawn: CGFloat {
        switch scene {
        case .lift: height
        case .workout, .friend, .program: min(height, 280)
        case .bar: min(height, 330)
        }
    }

    @ViewBuilder
    private var picture: some View {
        switch scene {
        case .workout(_, _, let lifts):
            WorkoutFloor(lifts, light: Self.light)
                .frame(width: Self.width / Self.scale, height: drawn / Self.scale)
                .scaleEffect(Self.scale)
        case .bar(_, _, let plates): BentBar(plates: plates, light: Self.light)
        case .lift(let exerciseID, _, _):
            LiftScene(exerciseID, light: Self.light, share: 0.52, leading: .openSky, tallest: 240)
        case .friend, .program: LinkPicture(scene: scene)
        }
    }
}

#Preview {
    VStack {
        ShareLand(
            .workout(
                name: "Lower", tally: "",
                lifts: [
                    .init("back-squat", sets: 5), .init("romanian-deadlift", sets: 5), .init("leg-press", sets: 4),
                ]), height: 224)
        ShareLand(
            .bar(figure: "", lift: "", plates: [45, 45, 10, 5].map { WeightPlate($0, metric: false) }),
            height: 300)
        ShareLand(.lift(exerciseID: "pull-up", title: "", detail: ""), height: 300)
    }
}
