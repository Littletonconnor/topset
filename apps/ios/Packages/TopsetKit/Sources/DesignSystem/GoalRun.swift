import SwiftUI

/// The lifter on the way to a flag, as far along as `share` of it, with the
/// way they came in blue and dots on to the flag. Past it once they made it. It fills its
/// frame, the ground at its foot, and says nothing to VoiceOver.
public struct GoalRun: View {
    private let exerciseID: String
    private let share: Double
    private let light: TrailLight

    /// - Parameters:
    ///   - exerciseID: whose drawing it is, "outdoor-run" or "walk".
    ///   - share: 0 at the start, 1 for a goal that is met.
    public init(_ exerciseID: String, share: Double, light: TrailLight) {
        self.exerciseID = exerciseID
        self.share = share
        self.light = light
    }

    public var body: some View {
        GeometryReader { proxy in
            let layout = GoalRunLayout(size: proxy.size, share: share)
            ZStack(alignment: .topLeading) {
                Landscape(
                    light: light,
                    stage: .init(foot: GoalRunLayout.foot, behind: layout.plate, radius: GoalRunLayout.radius))
                Canvas { context, _ in road(layout, in: context) }
                LitLifter(drawing: ExerciseIconMap.drawing(for: exerciseID), light: light, layout: layout.lifter)
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    private func road(_ layout: GoalRunLayout, in context: GraphicsContext) {
        let ground = { (_: CGFloat) in layout.ground }
        let round = { (line: CGFloat) in StrokeStyle(lineWidth: line, lineCap: .round) }
        if layout.here < layout.flag {
            context.stroke(
                LandPainter.along(from: min(layout.here + 30, layout.flag), to: layout.flag, ground),
                with: .color(.white), style: StrokeStyle(lineWidth: 3.2, lineCap: .round, dash: [0.1, 8.4]))
        }
        let behind = LandPainter.along(from: -8, to: layout.here, ground)
        context.stroke(behind, with: .color(.white), style: round(6.6))
        context.stroke(behind, with: .color(Palette.accent), style: round(3.5))
        FlagPainter(height: 52, light: light, cloth: Palette.recordShape)
            .paint(at: CGPoint(x: layout.flag, y: layout.ground), in: context)
    }
}

/// Where the lifter, the flag and the plate are.
nonisolated struct GoalRunLayout: Equatable {
    let size: CGSize
    /// 0 to 1.
    let share: Double

    static let foot: CGFloat = 38
    static let figure: CGFloat = 98
    static let radius: CGFloat = 46
    /// The flag's pole, in from the trailing edge, with room for its cloth.
    private static let trailing: CGFloat = 48
    private static let start: CGFloat = 44
    /// How far short of the flag a lifter with some to go stands, and how far past it one who made it does.
    private static let short: CGFloat = 40

    /// The middle of the road.
    var ground: CGFloat { size.height - 22 }
    var flag: CGFloat { size.width - Self.trailing - (share >= 1 ? Self.short : 0) }
    /// The lifter's middle.
    var here: CGFloat {
        guard share < 1 else { return flag + Self.short }
        return Self.start + max(0, flag - Self.short - Self.start) * max(0, share)
    }
    /// The plate is behind the flag, where the lifter is going.
    var plate: CGPoint { CGPoint(x: flag - 24, y: size.height - 84) }

    @MainActor var lifter: LiftSceneLayout {
        LiftSceneLayout(
            size: size, across: here / max(size.width, 1), share: Self.figure / max(size.height, 1),
            clear: size.height - ground)
    }
}

#Preview {
    VStack {
        ForEach([0, 0.3, 0.7, 1], id: \.self) { share in
            GoalRun("outdoor-run", share: share, light: share < 1 ? .day : .dusk).frame(height: 190)
        }
    }
    .padding()
}
