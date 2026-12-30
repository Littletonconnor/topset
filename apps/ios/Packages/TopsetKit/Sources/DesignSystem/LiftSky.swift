import SwiftUI

/// The sky a lift's chart is drawn on: low hills, so the chart has clear sky
/// behind it, the plate in the sky, and the lifter on the ground. The ground runs on under `floor`, where words go. It fills its
/// frame and says nothing to VoiceOver.
public struct LiftSky: View, Equatable {
    private let exerciseID: String
    private let light: TrailLight
    private let floor: CGFloat
    private let plate: CGPoint
    private let lifter: CGFloat
    private let figure: CGFloat
    private let radius: CGFloat

    /// Half the plate in the sky.
    public nonisolated static let plateRadius: CGFloat = 104
    /// How far above the top the sky goes on, for a page pulled down.
    static let above: CGFloat = 800

    /// - Parameters:
    ///   - exerciseID: a catalog slug such as "barbell-bench-press".
    ///   - floor: how far down the ground starts.
    ///   - plate: the plate's middle.
    ///   - lifter: the lifter's middle, across.
    ///   - figure: how large the lifter is.
    ///   - radius: half the plate.
    public init(
        _ exerciseID: String, light: TrailLight, floor: CGFloat, plate: CGPoint, lifter: CGFloat, figure: CGFloat,
        radius: CGFloat = LiftSky.plateRadius
    ) {
        self.exerciseID = exerciseID
        self.light = light
        self.floor = floor
        self.plate = plate
        self.lifter = lifter
        self.figure = figure
        self.radius = radius
    }

    public var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                SkyLand(light: light, floor: floor, plate: plate, radius: radius)
                    // Across only, as pins make room beside the lifter. Words that arrive move the ground at once, and
                    // the plate with it: gliding down after them drew the whole sky again for half a second.
                    .motion(.layout, value: plate.x)
                LitLifter(
                    drawing: ExerciseIconMap.drawing(for: exerciseID), light: light,
                    layout: Self.layout(proxy.size, floor: floor, lifter: lifter, figure: figure))
            }
        }
        .background(alignment: .top) {
            light.wordSky[0].frame(height: Self.above).offset(y: 1 - Self.above)
        }
        .accessibilityHidden(true)
    }

    /// The lifter's feet a little in front of where the ground starts.
    static func layout(_ size: CGSize, floor: CGFloat, lifter: CGFloat, figure: CGFloat) -> LiftSceneLayout {
        LiftSceneLayout(
            size: size, across: lifter / max(size.width, 1), share: figure / max(size.height, 1),
            clear: size.height - floor - 3)
    }
}

/// The sky, the plate and the ground, with the plate part of the way there while it moves.
struct SkyLand: View, Animatable {
    let light: TrailLight
    let floor: CGFloat
    var plate: CGPoint
    var radius = LiftSky.plateRadius

    var animatableData: CGPoint.AnimatableData {
        get { plate.animatableData }
        set { plate.animatableData = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let painter = LandPainter(
                size: size, light: light,
                sun: CGRect(x: plate.x - radius, y: plate.y - radius, width: radius * 2, height: radius * 2),
                plate: light.wordPlate)
            painter.sky(depth: floor * 1.2, bands: light.wordSky, in: context)
            for hill in [
                Hill(rise: 17, swell: 9, turns: 5, start: 1, color: light.far.lit),
                Hill(rise: 6, swell: 7, turns: 7, start: 3.2, color: light.near.lit),
            ] {
                let edge = LandPainter.below(size) { x in
                    floor - hill.rise - hill.swell * sin(x / max(size.width, 1) * hill.turns + hill.start)
                }
                context.fill(edge, with: .color(hill.color))
            }
            painter.ground(
                under: { floor + 1.5 * sin($0 / max(size.width, 1) * 6) }, from: floor, in: context)
            painter.grain(in: context)
        }
    }

    /// One low roll of land.
    private struct Hill {
        /// How high it stands over the ground.
        let rise: CGFloat
        let swell: CGFloat
        let turns: CGFloat
        let start: CGFloat
        let color: Color
    }
}

/// A sky with words and white dots all the way down it.
extension TrailLight {
    /// Darker at dusk than the usual one, so white reads down to the ground.
    var wordSky: [Color] { RackInks(self).sky }

    /// Dimmed while the ink is white, so words and a white dot show on it.
    var wordPlate: PlateInks {
        switch self {
        case .day: plate
        case .dusk: PlateInks(rim: Self.color(0xBE5540), face: Self.color(0xC1533F), hub: Self.color(0xF2A77A))
        case .night: PlateInks(rim: Self.color(0x4C6CB4), face: Self.color(0x36549A), hub: Self.color(0x8FACE8))
        }
    }

    /// What was gained, in words and plates on the ground.
    public static let gold = color(0xFFC83A)
    /// The plates of before, lit so they show there too.
    static let setBlue = color(0x6DB9FF)

    /// Quieter words on the ground, such as the months under a chart.
    public var groundInk: Color {
        switch self {
        case .day: Self.color(0xDCEFEA)
        case .dusk: Self.color(0xE6DDF7)
        case .night: Self.color(0xC9D7F5)
        }
    }
}

#Preview {
    ScrollView {
        ForEach(TrailLight.allCases, id: \.self) { light in
            LiftSky(
                "barbell-bench-press", light: light, floor: 432, plate: CGPoint(x: 336, y: 262), lifter: 300,
                figure: 104
            )
            .frame(width: 402, height: 518)
        }
    }
}
