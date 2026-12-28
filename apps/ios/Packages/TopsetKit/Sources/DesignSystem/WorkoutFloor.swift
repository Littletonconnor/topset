import SwiftUI

/// A workout's lifts side by side on one floor in the order they come, a small plate under each for every set, with
/// the plate in the sky behind the one that's next. It says nothing to VoiceOver: the list under it does.
public struct WorkoutFloor: View {
    public nonisolated struct Lift: Equatable, Sendable {
        let exerciseID: String
        let sets: Int

        public init(_ exerciseID: String, sets: Int) {
            self.exerciseID = exerciseID
            self.sets = sets
        }
    }

    private let lifts: [Lift]
    private let light: TrailLight

    /// More than this are too small to tell apart.
    public nonisolated static let most = 5
    /// The floor and the lifters on it; the words end above them.
    public nonisolated static let room: CGFloat = 84

    /// - Parameter lifts: in order; the first is the one that's next.
    public init(_ lifts: [Lift], light: TrailLight) {
        self.lifts = Array(lifts.prefix(Self.most))
        self.light = light
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = WorkoutFloorShape(size: proxy.size, count: lifts.count)
            ZStack(alignment: .topLeading) {
                Landscape(light: light, stage: shape.stage)
                ForEach(Array(lifts.enumerated()), id: \.offset) { index, lift in
                    let column = shape.column(index)
                    LitLifter(
                        drawing: ExerciseIconMap.drawing(for: lift.exerciseID), light: light, layout: shape.lifter
                    )
                    .frame(width: column.width, height: column.height)
                    .offset(x: column.minX)
                }
                Arriving { progress in
                    Canvas { context, _ in
                        for index in lifts.indices { sets(index, shape, progress, in: context) }
                    }
                }
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    /// A lift's sets as plates on a sleeve in the ground, slid on as the picture opens.
    private func sets(_ index: Int, _ shape: WorkoutFloorShape, _ progress: Double, in context: GraphicsContext) {
        let plates = shape.sets(lifts[index].sets, on: index)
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
            PlateSlab(width: plate.width, height: plate.height, inks: .init(TrailLight.color(0x6DB9FF)))
                .paint(in: placed)
        }
    }
}

/// Where the lifters and their sets go.
struct WorkoutFloorShape: Equatable {
    let size: CGSize
    let count: Int

    private static let foot: CGFloat = 23
    private static let margin: CGFloat = 10

    private var step: CGFloat { (size.width - Self.margin * 2) / CGFloat(max(count, 1)) }
    private var figure: CGFloat { min(step * 1.04, WorkoutFloor.room - Self.foot - 2, size.height - Self.foot) }

    /// The plate behind the first lifter.
    var stage: Landscape.Stage {
        .init(
            foot: Self.foot, up: Self.foot + figure * 0.5,
            trailing: size.width - Self.margin - step / 2, radius: figure * 0.56)
    }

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
