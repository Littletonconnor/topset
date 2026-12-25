import SwiftUI

/// Which way a trail goes.
public enum TrailSlope: Sendable, CaseIterable {
    case up, level, down

    /// How much higher the trail ends than it starts, as a part of the picture's height.
    var rise: CGFloat {
        switch self {
        case .up: 0.24
        case .level: 0
        case .down: -0.24
        }
    }
}

/// A lifter on a trail that goes up, stays level or comes down, for a choice
/// about where something heads. Words go over the sky on the leading side. It
/// says nothing to VoiceOver.
struct SlopeScene: View {
    private let exerciseID: String
    private let slope: TrailSlope
    private let light: TrailLight

    /// Where the lifter stands.
    private static let across: CGFloat = 0.8

    init(_ exerciseID: String, slope: TrailSlope, light: TrailLight) {
        self.exerciseID = exerciseID
        self.slope = slope
        self.light = light
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let feet = Self.height(at: Self.across, slope: slope)
            let layout = LiftSceneLayout(
                size: size, across: Self.across, share: 0.6, clear: size.height * (1 - feet))
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    let painter = LandPainter(size: size, light: light, sun: layout.sun)
                    painter.sky(hasWords: true, in: context)
                    painter.mountains(
                        .init(peaks: LandPainter.farUnderWords, inks: light.far, foot: size.height), in: context)
                    painter.haze(foot: size.height * 0.95, height: size.height * 0.4, opacity: 0.5, in: context)
                    let line = [0, 1].map { (x: CGFloat) in
                        CGPoint(x: x * size.width, y: Self.height(at: x, slope: slope) * size.height)
                    }
                    SandTrail(line: line, width: 11).paint(on: size, light: light, sun: layout.sun, in: context)
                    painter.grain(in: context)
                }
                LitLifter(drawing: ExerciseIconMap.drawing(for: exerciseID), light: light, layout: layout)
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    /// How far down the picture the trail is, both as parts of the picture.
    static func height(at across: CGFloat, slope: TrailSlope) -> CGFloat {
        0.84 - slope.rise * (across - 0.5)
    }
}

/// A hill with a sand path along its top edge: the ground a weight goal is
/// drawn on.
struct SandTrail {
    /// The middle of the path, from one edge of the picture to the other.
    let line: [CGPoint]
    let width: CGFloat

    func paint(on size: CGSize, light: TrailLight, sun: CGRect, in context: GraphicsContext) {
        HillPainter(size: size, light: light, sun: sun).paint(under: line, in: context)
        let path = Path { $0.addLines(line) }
        let style = { (width: CGFloat) in StrokeStyle(lineWidth: width, lineCap: .butt, lineJoin: .round) }
        context.stroke(path, with: .color(light.shadow.opacity(0.18)), style: style(width + 2))
        context.stroke(path, with: .color(light.plate.rim), style: style(width))
    }
}

#Preview {
    VStack {
        ForEach(TrailSlope.allCases, id: \.self) { slope in
            SlopeScene("dumbbell-curl", slope: slope, light: .day).frame(height: 118)
        }
    }
}
