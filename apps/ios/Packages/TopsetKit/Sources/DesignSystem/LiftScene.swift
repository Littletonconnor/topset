import SwiftUI

/// An exercise's drawing, large, standing in front of the plate in the sky at
/// this hour: what the lifter is about to do. It fills its frame, so the frame
/// sets how large the lifter is. A treadmill, a bike or a class is in a gym, with
/// the land through its window, and a swimmer is in a pool. It says nothing to VoiceOver: the words beside it do.
public struct LiftScene: View {
    private let exerciseID: String
    private let light: TrailLight
    private let across: CGFloat
    private let share: CGFloat
    private let leading: LeadingLand
    private let clear: CGFloat
    private let tallest: CGFloat
    private let title: CGFloat
    private var play: LiftPlay?
    private var hasTrail = false
    private var closeUp: CloseUp?

    /// - Parameters:
    ///   - exerciseID: a catalog slug such as "barbell-bench-press".
    ///   - light: the hour the scene is in.
    ///   - across: where the lifter stands, from 0 at the leading edge to 1. The plate is behind them, so words go on the other side.
    ///   - share: how much of the height the drawing takes, less where words need the sky.
    ///   - leading: what stands on the leading side, where words may be.
    ///   - clear: the height at the foot of the scene a button covers, which the lifter stands above.
    ///   - tallest: the most the drawing grows to in a tall scene, so the plate behind it stays clear of the words.
    ///   - title: points at the top that a title and its buttons take, which the plate stays under.
    public init(
        _ exerciseID: String, light: TrailLight, across: CGFloat = 0.5, share: CGFloat = 0.84,
        leading: LeadingLand = .hills, clear: CGFloat = 0, tallest: CGFloat = .infinity,
        title: CGFloat = 0
    ) {
        self.exerciseID = exerciseID
        self.light = light
        self.across = across
        self.share = share
        self.leading = leading
        self.clear = clear
        self.tallest = tallest
        self.title = title
    }

    public var body: some View {
        GeometryReader { proxy in
            let name = ExerciseIconMap.drawing(for: exerciseID)
            let layout = LiftSceneLayout(
                size: proxy.size, across: closeUp?.across ?? across, share: closeUp?.share ?? share, clear: clear,
                tallest: tallest, sink: closeUp.map { $0.sink * proxy.size.height } ?? 0,
                room: play?.motion.room(feet: DrawingFeet.height(of: name)),
                place: ScenePlace(exerciseID: exerciseID, drawing: name), leading: leading, title: title)
            ZStack(alignment: .topLeading) {
                Landscape(light: light, layout: layout, leading: leading)
                if hasTrail, layout.place == .land { TrailLine(light: light, layout: layout) }
                if let play {
                    MovingLifter(drawing: name, light: light, layout: layout, play: play)
                } else {
                    LitLifter(drawing: name, light: light, layout: layout)
                }
                if layout.place == .pool {
                    // Over the swimmer, so they are in it.
                    Canvas { context, _ in PoolPainter(layout: layout, light: light).paintWater(in: context) }
                }
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    /// The scene from nearer, on the part of the lifter a choice is about. Nil shows all of them.
    func from(_ closeUp: CloseUp?) -> Self {
        var scene = self
        scene.closeUp = closeUp
        return scene
    }

    /// The scene with a trail at the lifter's feet, where they are out on the land.
    func onTrail() -> Self {
        var scene = self
        scene.hasTrail = true
        return scene
    }

    /// The scene with its lifter doing the lift. Nil leaves them still.
    func playing(_ play: LiftPlay?) -> Self {
        var scene = self
        scene.play = play
        return scene
    }
}

/// Where the lifter stands on a small widget: low enough that three lines of
/// words end above the plate behind them.
public enum SmallScene {
    public static let across: CGFloat = 0.68
    public static let share: CGFloat = 0.45
}

/// How far a moving lifter and the weight go, in sides of the drawing.
nonisolated struct LiftRoom: Equatable {
    /// Above the drawing's feet, and below them.
    let rise: CGFloat
    let sink: CGFloat
    /// From the drawing's left edge.
    let left: CGFloat
    let right: CGFloat
}

/// Where everything in the scene goes.
struct LiftSceneLayout: Equatable {
    let size: CGSize
    let across: CGFloat
    var share: CGFloat = 0.84
    /// What a button covers at the foot of the scene.
    var clear: CGFloat = 0
    /// The most the drawing grows to.
    var tallest: CGFloat = .infinity
    /// How far the ground is under where it usually is, for a scene from nearer.
    var sink: CGFloat = 0
    /// The room a moving lifter needs. Nil for one who stays still.
    var room: LiftRoom?
    var place = ScenePlace.land
    var leading = LeadingLand.hills
    /// What a title and its buttons take at the top of the scene.
    var title: CGFloat = 0

    var indoors: Bool { place != .land }

    /// A floor in front of the lifter, unless words need the sky that far down.
    private var hasDeepFloor: Bool { indoors && leading != .openSky }

    /// Where a window's bars are, from 0 to 1 across it: none behind the words, and either side of a title.
    var windowBars: [CGFloat] {
        title > 0 ? [0.27, 0.71] : [0.06, 0.4, 0.86].filter { !hasWordsBeside || $0 > across }
    }

    /// The lifter stands so far to one side that words go on the other, over the sky.
    var hasWordsBeside: Bool { across > 0.65 }

    /// The drawing's square side, small enough that a lifter standing above a button keeps their head in the picture.
    var figure: CGFloat {
        min(
            size.height * share, size.width * 0.8, tallest, clear > 0 ? ground * 0.9 : .infinity,
            title > 0 ? max(0, ground - title) / Self.reach : .infinity,
            room.map { (ground - Space.s2) / ($0.rise + $0.sink) } ?? .infinity,
            room.map { (size.width * (1 - Self.words) - Space.s1) / ($0.right - $0.left) } ?? .infinity)
    }
    /// Where the lifter's feet are.
    var ground: CGFloat { min(size.height * (hasDeepFloor ? 0.89 : 0.93), size.height - clear) + sink }
    /// Where the land meets the ground, or a window the floor.
    var floor: CGFloat { hasDeepFloor ? ground - size.height * 0.09 : size.height * 0.86 + sink }

    /// Moves the drawing so its lowest line, `feet` of the way down it, is on the ground.
    /// A lift that goes lower than that starts in the air, and one that reaches past the edge starts further in.
    func place(feet: CGFloat) -> CGSize {
        let middle = size.width * across - figure / 2
        let inside = room.map { size.width - Space.s1 - figure * $0.right } ?? .infinity
        return CGSize(width: min(middle, inside), height: ground - figure * (feet + (room?.sink ?? 0)))
    }

    /// How far above the ground the plate's top is, in sides of the drawing.
    private static let reach: CGFloat = 1.05

    /// How much of the width a lifter who stands beside the words leaves them.
    static let words: CGFloat = 0.4

    /// The plate in the sky, right behind the lifter and as tall as they are.
    var sun: CGRect {
        let radius = figure * 0.5
        return CGRect(
            x: size.width * across - radius, y: ground - figure * 0.55 - radius, width: radius * 2, height: radius * 2)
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
