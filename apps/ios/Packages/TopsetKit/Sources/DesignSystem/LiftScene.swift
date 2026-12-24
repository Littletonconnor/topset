import SwiftUI

/// An exercise's drawing, large, standing in front of the plate in the sky at
/// this hour: what the lifter is about to do. It fills its frame, so the frame
/// sets how large the lifter is. A treadmill is in a gym, with the land
/// through its window. It says nothing to VoiceOver: the words beside it do.
public struct LiftScene: View {
    private let exerciseID: String
    private let light: TrailLight
    private let across: CGFloat
    private let share: CGFloat
    private let hasLowHills: Bool

    /// - Parameters:
    ///   - exerciseID: a catalog slug such as "barbell-bench-press".
    ///   - light: the hour the scene is in.
    ///   - across: where the lifter stands, from 0 at the leading edge to 1. The plate is behind them, so words go on the other side.
    ///   - share: how much of the height the drawing takes, less where words need the sky.
    ///   - hasLowHills: words fill the leading side, so its hills stay under them.
    public init(
        _ exerciseID: String, light: TrailLight, across: CGFloat = 0.5, share: CGFloat = 0.84, hasLowHills: Bool = false
    ) {
        self.exerciseID = exerciseID
        self.light = light
        self.across = across
        self.share = share
        self.hasLowHills = hasLowHills
    }

    public var body: some View {
        GeometryReader { proxy in
            let name = ExerciseIconMap.drawing(for: exerciseID)
            let layout = LiftSceneLayout(
                size: proxy.size, across: across, share: share,
                indoors: exerciseID.contains("treadmill") && ["run", "walk"].contains(name))
            ZStack(alignment: .topLeading) {
                Landscape(light: light, layout: layout, hasLowHills: hasLowHills)
                LitLifter(drawing: name, light: light, layout: layout)
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }
}

/// Where the lifter stands on a small widget: low enough that three lines of
/// words end above the plate behind them.
public enum SmallScene {
    public static let across: CGFloat = 0.68
    public static let share: CGFloat = 0.45
}

/// Where everything in the scene goes.
struct LiftSceneLayout: Equatable {
    let size: CGSize
    let across: CGFloat
    var share: CGFloat = 0.84
    /// On a treadmill, in a gym.
    var indoors = false

    /// The lifter stands so far to one side that words go on the other, over the sky.
    var hasWordsBeside: Bool { across > 0.65 }

    /// The drawing's square side.
    var figure: CGFloat { min(size.height * share, size.width * 0.8) }
    /// Where the lifter's feet are.
    var ground: CGFloat { size.height * (indoors ? 0.89 : 0.93) }

    /// Moves the drawing so its lowest line, `feet` of the way down it, is on the ground.
    func place(feet: CGFloat) -> CGSize {
        CGSize(width: size.width * across - figure / 2, height: ground - figure * feet)
    }

    /// The plate in the sky, right behind the lifter and as tall as they are.
    var sun: CGRect {
        let radius = figure * 0.5
        return CGRect(
            x: size.width * across - radius, y: ground - figure * 0.55 - radius, width: radius * 2, height: radius * 2)
    }
}

/// How far down its square each drawing goes. The drawings leave different
/// room under the lifter, and a lifter must stand on the ground. Measured
/// ahead of time into `DrawingFeet.json`, because finding it means drawing the
/// lifter once more, which held up the first look at every new lift.
/// `LiftSceneTests` measures every drawing again and prints the table a new
/// or changed drawing needs.
enum DrawingFeet {
    /// The rows of the small copy each drawing was measured on.
    nonisolated static let rows = 48
    /// The lowest row each drawing reaches, counting from 1 at the top.
    nonisolated static let lowest: [String: Int] = ExerciseIconMap.read("DrawingFeet")

    /// From 0 at the top to 1 at the bottom.
    static func height(of drawing: String) -> CGFloat {
        lowest[drawing].map { CGFloat($0) / CGFloat(rows) } ?? 1
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        ForEach(TrailLight.allCases, id: \.self) { light in
            LiftScene("pull-up", light: light, across: 0.6)
                .frame(height: 148)
                .clipShape(.rect(cornerRadius: Radius.xl))
        }
    }
    .padding()
    .background(Palette.bg)
}
