import SwiftUI

/// Someone doing a bodyweight set, large, on open land in front of the plate
/// in the sky. On a card it is the exercise's own scene. It says nothing to VoiceOver: the words beside it do.
public struct BodyweightSet: View {
    private let exerciseID: String
    private let light: TrailLight
    private let place: PicturePlace

    /// - Parameter exerciseID: a catalog slug such as "push-up".
    public init(_ exerciseID: String, light: TrailLight, place: PicturePlace = .card) {
        self.exerciseID = exerciseID
        self.light = light
        self.place = place
    }

    public var body: some View {
        if place == .card { LiftScene(exerciseID, light: light) } else { screen }
    }

    private var screen: some View {
        GeometryReader { proxy in
            let shape = BodyweightSetShape(room: PictureRoom(proxy.size, place: place))
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    FieldPainter(size: size, light: light, horizon: shape.horizon, sun: shape.sun).paint(in: context)
                    LandPainter(size: size, light: light, sun: .zero).grain(in: context)
                }
                LitLifter(drawing: ExerciseIconMap.drawing(for: exerciseID), light: light, layout: shape.layout)
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }
}

/// Where the lifter and the plate go between the words and the panel.
struct BodyweightSetShape: Equatable {
    let ground: CGFloat
    let horizon: CGFloat
    let sun: CGRect
    let layout: LiftSceneLayout

    init(room: PictureRoom) {
        let size = room.size
        let tallest = min(330, room.height * 0.72)
        ground = room.foot - room.height * 0.18
        layout = LiftSceneLayout(size: size, across: 0.5, clear: size.height - ground, tallest: tallest)
        horizon = ground - layout.figure * 0.36
        sun = CGRect(
            center: CGPoint(x: size.width / 2, y: ground - layout.figure * 0.5), radius: layout.figure * 0.42)
    }
}

#Preview {
    BodyweightSet("push-up", light: .day, place: .screen(covered: 260, words: 160)).ignoresSafeArea()
}
