import SwiftUI

/// One lane, from the start to where its runner is: the lifter's own in blue
/// with a lit edge and a shaded one, and a bright line where each has got to.
struct LaneFill: View, Animatable {
    let shape: LaneShape
    let lane: Int
    let mine: Bool
    var minutes: Double

    var animatableData: Double {
        get { minutes }
        set { minutes = newValue }
    }

    var body: some View {
        Canvas { context, _ in
            guard minutes > 0 else { return }
            let left = CGFloat(lane)
            let band = { (from: CGFloat, to: CGFloat, start: Double) in
                LanePainter.band(shape, lanes: left + from...left + to, minutes: start...max(start, minutes))
            }
            guard mine else {
                context.fill(band(0.06, 0.94, 0), with: .color(.white.opacity(0.3)))
                context.fill(band(0.06, 0.94, minutes - tip), with: .color(.white.opacity(0.75)))
                return
            }
            context.fill(
                band(0.06, 0.94, 0),
                with: LandPainter.down(
                    [Palette.accent.mix(with: .white, by: 0.3), Palette.accent], from: shape.point(0, minutes).y,
                    to: shape.foot))
            context.fill(band(0.06, 0.12, 0), with: .color(.white.opacity(0.45)))
            context.fill(band(0.88, 0.94, 0), with: .color(.black.opacity(0.22)))
            context.fill(band(0.06, 0.94, minutes - tip), with: .color(TrailLight.color(0xCFE8FF)))
        }
    }

    /// How many minutes the line at its end is thick.
    private var tip: Double { min(minutes, shape.span * 0.012) }
}

/// Draws the track, its lanes' numbers and its white lines.
struct LanePainter {
    let shape: LaneShape
    let light: TrailLight

    static func band(_ shape: LaneShape, lanes: ClosedRange<CGFloat>, minutes: ClosedRange<Double>) -> Path {
        LandPainter.shape([
            shape.point(lanes.lowerBound, minutes.lowerBound), shape.point(lanes.upperBound, minutes.lowerBound),
            shape.point(lanes.upperBound, minutes.upperBound), shape.point(lanes.lowerBound, minutes.upperBound),
        ])
    }

    func ground(in context: GraphicsContext) {
        let (lanes, whole) = (CGFloat(shape.lanes), shape.edge...shape.end)
        context.fill(Self.band(shape, lanes: -0.05...lanes + 0.05, minutes: whole), with: .color(.white))
        let clay = Self.band(shape, lanes: 0...lanes, minutes: whole)
        let top = shape.point(0, shape.end).y
        context.fill(clay, with: LandPainter.down(light.clay, from: top, to: shape.room.size.height))
        var worn = context
        worn.clip(to: clay)
        ClaySpecks(light: light).paint(
            over: CGRect(x: 0, y: top, width: shape.room.size.width, height: shape.room.size.height - top), in: worn)
        if !shape.room.isCard { numbers(in: context) }
    }

    /// Painted on each lane behind the start, flat on the ground.
    private func numbers(in context: GraphicsContext) {
        let minutes = -shape.span * 0.1
        let near = shape.scale(minutes)
        let tall = min(30, shape.half * 1.1 / CGFloat(shape.lanes)) * near
        for lane in 0..<shape.lanes {
            let spot = shape.point(CGFloat(lane) + 0.5, minutes)
            var painted = context
            painted.translateBy(x: spot.x, y: spot.y)
            painted.scaleBy(x: 1, y: 0.5)
            GearLetters(words: "\(lane + 1)", size: tall, width: 60, ink: .white.opacity(0.9)).paint(in: painted)
        }
    }

    func lines(in context: GraphicsContext) {
        let lanes = CGFloat(shape.lanes)
        for lane in 1..<max(shape.lanes, 1) {
            let (middle, half) = (CGFloat(lane), 0.012 * lanes)
            context.fill(
                Self.band(shape, lanes: middle - half...middle + half, minutes: shape.edge...shape.end),
                with: .color(.white))
        }
        for minutes in shape.marks {
            let (from, to) = (shape.point(0, minutes), shape.point(lanes, minutes))
            let tall = (minutes == 0 ? 5 : 2.2) * shape.scale(minutes) + 0.6
            context.fill(
                Path(CGRect(x: from.x, y: from.y - tall / 2, width: to.x - from.x, height: tall)),
                with: .color(.white.opacity(minutes == 0 ? 1 : 0.75)))
        }
    }
}
