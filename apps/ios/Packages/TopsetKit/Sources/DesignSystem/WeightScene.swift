import SwiftUI

/// The lifter on the leading side and the weight they pick up on the other,
/// out on the land at this hour with the plate in the sky behind the weight.
/// It fills its frame and says nothing to VoiceOver: the words beside it do.
public struct WeightScene<Gear: View>: View {
    private let exerciseID: String
    private let light: TrailLight
    private let gear: Gear

    /// - Parameters:
    ///   - exerciseID: a catalog slug such as "barbell-bench-press".
    ///   - light: the hour the scene is in.
    ///   - gear: the weight, which gets the trailing side and the whole height.
    public init(_ exerciseID: String, light: TrailLight, @ViewBuilder gear: () -> Gear) {
        self.exerciseID = exerciseID
        self.light = light
        self.gear = gear()
    }

    public var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let drawing = ExerciseIconMap.drawing(for: exerciseID)
            ZStack(alignment: .topLeading) {
                Landscape(light: light, plate: WeightSceneLayout.sun(in: size))
                LitLifter(drawing: drawing, light: light, layout: WeightSceneLayout.lifter(in: size))
                gear
                    .frame(width: size.width - WeightSceneLayout.gear(in: size), height: size.height)
                    .offset(x: WeightSceneLayout.gear(in: size))
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }
}

/// Where the lifter, the weight and the plate in the sky go.
enum WeightSceneLayout {
    static func lifter(in size: CGSize) -> LiftSceneLayout {
        LiftSceneLayout(size: size, across: 0.22, share: 0.82)
    }

    /// Where the weight's side starts.
    static func gear(in size: CGSize) -> CGFloat { size.width * 0.47 }

    /// Right behind the middle of the weight.
    static func sun(in size: CGSize) -> CGRect {
        CGRect(center: CGPoint(x: (gear(in: size) + size.width) / 2, y: size.height * 0.5), radius: size.height * 0.42)
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        WeightScene("leg-press", light: .day) {
            LoadedPin(plates: [45, 45, 10].map { WeightPlate($0, metric: false) }, label: "100")
        }
        WeightScene("pull-up", light: .dusk) { LoadedPin(sets: ["10", "9"]) }
        WeightScene("dumbbell-bench-press", light: .night) { GymWeight(.dumbbell, label: "60") }
    }
    .frame(height: 480)
}
