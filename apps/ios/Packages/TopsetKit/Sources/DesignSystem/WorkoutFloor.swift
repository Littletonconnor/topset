import SwiftUI

/// A workout's lifts side by side on one floor in the order they come, a small plate under each for every set, with
/// the plate in the sky behind the one that's next. It says nothing to VoiceOver: the list under it does.
public struct WorkoutFloor: View {
    public nonisolated struct Lift: Equatable, Sendable {
        let exerciseID: String
        let sets: Int
        let isBest: Bool

        /// - Parameters:
        ///   - sets: a plate each; none for a friend's lift, whose sets aren't shared.
        ///   - isBest: a new best: its plates are gold, or a star stands under it with no plates.
        public init(_ exerciseID: String, sets: Int, isBest: Bool = false) {
            self.exerciseID = exerciseID
            self.sets = sets
            self.isBest = isBest
        }
    }

    private let lifts: [Lift]
    private let light: TrailLight
    private let tallest: CGFloat
    private let hasLand: Bool

    /// More than this are too small to tell apart.
    public nonisolated static let most = 5
    /// The floor and the lifters on it; the words end above them.
    public nonisolated static let room: CGFloat = 84

    /// - Parameter lifts: in order; the first is the one that's next.
    public init(_ lifts: [Lift], light: TrailLight) {
        self.init(lifts, light: light, tallest: WorkoutFloorShape.tallest, hasLand: true)
    }

    /// The lifters and their plates alone, for a page's own sky.
    init(_ lifts: [Lift], light: TrailLight, tallest: CGFloat, hasLand: Bool, most: Int = Self.most) {
        self.lifts = Array(lifts.prefix(most))
        self.light = light
        self.tallest = tallest
        self.hasLand = hasLand
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = WorkoutFloorShape(size: proxy.size, count: lifts.count, tallest: tallest)
            ZStack(alignment: .topLeading) {
                if hasLand { Landscape(light: light, stage: shape.stage) }
                // One surface for them all: each of its own costs the phone a texture as the page opens.
                ZStack(alignment: .topLeading) {
                    ForEach(Array(lifts.enumerated()), id: \.offset) { index, lift in
                        let column = shape.column(index)
                        LitLifter(
                            drawing: ExerciseIconMap.drawing(for: lift.exerciseID), light: light, layout: shape.lifter
                        )
                        .frame(width: column.width, height: column.height)
                        .offset(x: column.minX)
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
                .drawingGroup()
                // Only the strip they lie in, which is painted on every frame while they slide on.
                let top = proxy.size.height - WorkoutFloorShape.foot
                Arriving { progress in
                    Canvas { context, _ in
                        var ground = context
                        ground.translateBy(x: 0, y: -top)
                        for index in lifts.indices { sets(index, shape, progress, in: ground) }
                    }
                }
                .frame(height: WorkoutFloorShape.foot)
                .offset(y: top)
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    /// A lift's sets as plates on a sleeve in the ground, slid on as the picture opens.
    private func sets(_ index: Int, _ shape: WorkoutFloorShape, _ progress: Double, in context: GraphicsContext) {
        let lift = lifts[index]
        if lift.isBest, lift.sets == 0 { star(under: index, shape, in: context) }
        let plates = shape.sets(lift.sets, on: index)
        guard let first = plates.first, let last = plates.last else { return }
        let sleeve = CGRect(x: first.minX - 4, y: first.midY - 1, width: last.maxX - first.minX + 8, height: 2)
        context.fill(Path(roundedRect: sleeve, cornerRadius: 1), with: .color(light.steel.bright))
        let share = Turns.share(index, of: lifts.count, at: progress)
        for (place, plate) in plates.enumerated() {
            let on = Turns.share(place, of: plates.count, at: share)
            guard on > 0 else { continue }
            var placed = context
            placed.translateBy(x: plate.midX + CGFloat(1 - on) * (last.maxX - plate.maxX), y: plate.midY)
            // Lit, so they show on the dark ground.
            let color = lift.isBest ? TrailLight.gold : TrailLight.setBlue
            PlateSlab(width: plate.width, height: plate.height, inks: .init(color))
                .paint(in: placed)
        }
    }

    private func star(under index: Int, _ shape: WorkoutFloorShape, in context: GraphicsContext) {
        let column = shape.column(index)
        var star = context.resolve(Image(systemName: "star.fill"))
        star.shading = .color(TrailLight.gold)
        context.draw(star, in: CGRect(center: CGPoint(x: column.midX, y: shape.size.height - 10), radius: 7))
    }
}

extension WorkoutFloor {
    /// A name under each lifter, in the ground their sets would lie in: the day it opens.
    public struct Names: View {
        private let names: [String]

        public init(_ names: [String]) { self.names = names }

        public var body: some View {
            HStack(spacing: 0) {
                ForEach(Array(names.enumerated()), id: \.offset) { _, name in
                    Text(verbatim: name).font(.topsetHeadline).foregroundStyle(.white)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, WorkoutFloorShape.margin)
            .padding(.top, -WorkoutFloorShape.foot)
            .inFixedShape()
            .accessibilityHidden(true)
        }
    }
}

/// Where the lifters and their sets go.
struct WorkoutFloorShape: Equatable {
    let size: CGSize
    let count: Int
    var tallest = Self.tallest

    /// The ground the plates lie in.
    static let foot: CGFloat = 23
    /// As tall as a lifter is on a card.
    static let tallest = WorkoutFloor.room - foot - 2
    static let margin: CGFloat = 10

    private var step: CGFloat { (size.width - Self.margin * 2) / CGFloat(max(count, 1)) }
    var figure: CGFloat { min(step * 1.04, tallest, size.height - Self.foot) }

    /// The plate behind the first lifter.
    var stage: Landscape.Stage {
        .init(
            foot: Self.foot, up: Self.foot + figure * 0.5,
            trailing: size.width - Self.margin - step / 2, radius: figure * 0.56)
    }

    /// The middle of the first lifter.
    var first: CGPoint { CGPoint(x: Self.margin + step / 2, y: size.height - Self.foot - figure * 0.5) }

    /// A lifter's part of the floor, wide enough for a bar held out to the sides.
    func column(_ index: Int) -> CGRect {
        CGRect(
            x: Self.margin + step * (CGFloat(index) + 0.5) - step * 0.75, y: 0, width: step * 1.5, height: size.height)
    }

    /// How a lifter stands in their part.
    var lifter: LiftSceneLayout {
        LiftSceneLayout(
            size: CGSize(width: step * 1.5, height: size.height), across: 0.5, share: figure / max(size.height, 1),
            clear: Self.foot - 3)
    }

    /// The plates for a lift's sets, in the ground under it.
    func sets(_ sets: Int, on index: Int) -> [CGRect] {
        guard sets > 0 else { return [] }
        let gap: CGFloat = 2.4
        let width = min(5, (step - 10) / CGFloat(sets) - gap)
        let all = CGFloat(sets) * (width + gap) - gap
        let left = Self.margin + step * (CGFloat(index) + 0.5) - all / 2
        return (0..<sets).map {
            CGRect(x: left + CGFloat($0) * (width + gap), y: size.height - 16, width: width, height: 11)
        }
    }
}

#Preview {
    VStack {
        WorkoutFloor(
            [
                .init("barbell-bench-press", sets: 4), .init("barbell-row", sets: 4), .init("overhead-press", sets: 3),
                .init("lat-pulldown", sets: 3), .init("barbell-curl", sets: 3),
            ], light: .day)
        WorkoutFloor([.init("back-squat", sets: 5), .init("deadlift", sets: 3)], light: .dusk)
    }
    .frame(height: 310)
}
