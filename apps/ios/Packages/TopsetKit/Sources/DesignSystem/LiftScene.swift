import SwiftUI

/// An exercise's drawing, large, standing in a landscape in the light of the
/// hour: what the lifter is about to do. It fills its frame, so the frame
/// sets how large the lifter is. It says nothing to VoiceOver: the words
/// beside it do.
public struct LiftScene: View {
    private let exerciseID: String
    private let light: TrailLight
    private let across: CGFloat
    private let share: CGFloat
    private let sunAcross: CGFloat?

    /// - Parameters:
    ///   - exerciseID: a catalog slug such as "barbell-bench-press".
    ///   - light: the hour the scene is in.
    ///   - across: where the lifter stands, from 0 at the leading edge to 1.
    ///   - share: how much of the height the drawing takes, less where words need the sky.
    ///   - sunAcross: where the sun is, when words or a button need its usual place; past the edges leaves it out.
    public init(
        _ exerciseID: String, light: TrailLight, across: CGFloat = 0.5, share: CGFloat = 0.92, sunAcross: CGFloat? = nil
    ) {
        self.exerciseID = exerciseID
        self.light = light
        self.across = across
        self.share = share
        self.sunAcross = sunAcross
    }

    public var body: some View {
        GeometryReader { proxy in
            let layout = LiftSceneLayout(size: proxy.size, across: across, share: share, sunAcross: sunAcross)
            let name = ExerciseIconMap.drawing(for: exerciseID)
            ZStack(alignment: .topLeading) {
                Landscape(light: light, layout: layout)
                Image("exercise-\(name)", bundle: .module)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    // By day the drawing's greys are too close to the sky.
                    .colorMultiply(light == .day ? Color(red: 0.62, green: 0.68, blue: 0.76) : .white)
                    .environment(\.colorScheme, light == .day ? .light : .dark)
                    .frame(width: layout.figure, height: layout.figure)
                    .offset(layout.place(feet: DrawingFeet.height(of: name)))
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }
}

/// Where everything in the scene goes.
struct LiftSceneLayout: Equatable {
    let size: CGSize
    let across: CGFloat
    var share: CGFloat = 0.92
    var sunAcross: CGFloat?

    /// The drawing's square side.
    var figure: CGFloat { min(size.height * share, size.width * 0.8) }
    /// Where the lifter's feet are.
    var ground: CGFloat { size.height * 0.9 }

    /// Moves the drawing so its lowest line, `feet` of the way down it, is on the ground.
    func place(feet: CGFloat) -> CGSize {
        CGSize(width: size.width * across - figure / 2, height: ground - figure * feet)
    }

    var shadow: CGRect {
        CGRect(x: size.width * across - figure * 0.4, y: ground - 3, width: figure * 0.8, height: 7)
    }

    /// Beside the lifter and clear of the words: a lifter far to one side leaves
    /// the other side to words, so the sun stays in the corner behind them.
    private var sunMiddle: CGFloat {
        if across > 0.72 { return 0.945 }
        return across > 0.45 ? across - 0.38 : across + 0.42
    }

    var sun: CGRect {
        let side = min(34, size.height * 0.24)
        let middle = size.width * (sunAcross ?? sunMiddle)
        // A small lifter leaves the sky to the words, so the sun rises from behind the hills.
        let top: CGFloat = share < 0.7 ? 0.48 : 0.16
        return CGRect(x: middle - side / 2, y: size.height * top, width: side, height: side)
    }

    var stars: [CGRect] {
        [(0.06, 0.34), (0.22, 0.1), (0.4, 0.2), (0.7, 0.12), (0.83, 0.3), (0.95, 0.14)].map { x, y in
            CGRect(x: size.width * x, y: size.height * y, width: 2.2, height: 2.2)
        }
    }

    /// The hills behind: 0 is the far one.
    func ridge(_ index: Int, at x: CGFloat) -> CGFloat {
        let turn: CGFloat = x / max(size.width, 1)
        let base: CGFloat = [0.60, 0.74][index]
        let swell: CGFloat = [0.10, 0.07][index]
        let waves: CGFloat = [6.9, 10.4][index]
        let hill: CGFloat = swell * sin(turn * waves + CGFloat(index) * 2.4 + 0.6)
        return size.height * (base - hill - 0.02 * sin(turn * 19))
    }

    func floor(at x: CGFloat) -> CGFloat {
        size.height * (0.84 + 0.012 * sin(x / max(size.width, 1) * 5.2))
    }

    /// Everything under a line across the picture.
    func below(_ line: (CGFloat) -> CGFloat) -> Path {
        Path { path in
            path.move(to: CGPoint(x: 0, y: size.height))
            for x in stride(from: 0, through: size.width + 6, by: 6) {
                path.addLine(to: CGPoint(x: x, y: line(x)))
            }
            path.addLine(to: CGPoint(x: size.width + 6, y: size.height))
            path.closeSubpath()
        }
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
