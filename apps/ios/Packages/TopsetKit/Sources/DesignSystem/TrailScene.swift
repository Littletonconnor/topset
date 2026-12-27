import SwiftUI

/// The top of a page about cardio: the lifter large on a mountain trail, in
/// front of the plate at this hour, with the way they came in blue behind them.
/// Words go over the sky on the leading side. What is done in a gym or a pool
/// is drawn there instead. It fills its frame and says nothing to VoiceOver.
public struct TrailScene: View {
    private let exerciseID: String
    private let light: TrailLight
    private let tuck: CGFloat

    /// Where the lifter stands, across.
    nonisolated static let across: CGFloat = 0.755
    /// How large the lifter is.
    nonisolated static let figure: CGFloat = 188
    /// The ground in front of the lifter's feet.
    nonisolated static let front: CGFloat = 26
    /// How far above the top the sky goes on, for a page pulled down.
    private static let above: CGFloat = 800

    /// - Parameters:
    ///   - exerciseID: a catalog slug such as "outdoor-run".
    ///   - tuck: how much of the ground runs on under whatever comes next.
    public init(_ exerciseID: String, light: TrailLight, tuck: CGFloat = 0) {
        self.exerciseID = exerciseID
        self.light = light
        self.tuck = tuck
    }

    public var body: some View {
        LiftScene(
            exerciseID, light: light, across: Self.across, share: 0.8, clear: tuck + Self.front, tallest: Self.figure
        )
        .onTrail()
        .background(alignment: .top) {
            light.sky[0].frame(height: Self.above).offset(y: 1 - Self.above)
        }
        .accessibilityHidden(true)
    }
}

/// A trail along the ground at the lifter's feet: blue as far as they have
/// come, and dots on to the edge.
struct TrailLine: View {
    let light: TrailLight
    let layout: LiftSceneLayout

    var body: some View {
        Canvas { context, size in
            let here = size.width * layout.across
            let ground = { (x: CGFloat) in Self.height(at: x, here: here, ground: layout.ground) }
            let round = { (line: CGFloat) in StrokeStyle(lineWidth: line, lineCap: .round, lineJoin: .round) }
            context.stroke(
                LandPainter.along(from: here + layout.figure * 0.3, to: size.width + 10, ground), with: .color(.white),
                style: StrokeStyle(lineWidth: 3.4, lineCap: .round, dash: [0.1, 9]))
            let behind = LandPainter.along(from: -8, to: here, ground)
            var raised = context
            raised.addFilter(.shadow(color: light.shadow.opacity(0.42), radius: 2, y: 2))
            raised.stroke(behind, with: .color(.white), style: round(7))
            context.stroke(behind, with: .color(Palette.accent), style: round(3.6))
        }
        .accessibilityHidden(true)
    }

    /// It rises a little behind the lifter, and is level under their feet.
    nonisolated static func height(at across: CGFloat, here: CGFloat, ground: CGFloat) -> CGFloat {
        let back = min(max((here - across) / max(here, 1), 0), 1)
        return ground - 12 * back * back * (1 + 0.5 * sin(back * 5))
    }
}

#Preview {
    ScrollView {
        ForEach(TrailLight.allCases, id: \.self) { light in
            TrailScene("outdoor-run", light: light).frame(height: 420)
        }
        TrailScene("spin-bike", light: .day).frame(height: 420)
        TrailScene("swimming", light: .day).frame(height: 420)
    }
}
