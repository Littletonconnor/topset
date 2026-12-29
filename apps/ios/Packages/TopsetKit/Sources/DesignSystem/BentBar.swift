import SwiftUI

/// The bar a new best was lifted on, in a rack out on the land: this lift's own plates slide on a pair at a time and
/// the bar gives with each. Words go in the sky over it. It says nothing to VoiceOver: the words do.
public struct BentBar: View {
    private let plates: [WeightPlate]
    private let light: TrailLight
    private let hasLand: Bool

    /// How much of the picture's foot the bar takes; the words end above it.
    public nonisolated static let room: CGFloat = 100

    /// - Parameter plates: one side's, in the lifter's unit.
    public init(plates: [WeightPlate], light: TrailLight = .init(at: .now)) {
        self.init(plates: plates, light: light, hasLand: true)
    }

    /// The bar and its rack alone, for a page's own sky.
    init(plates: [WeightPlate], light: TrailLight, hasLand: Bool) {
        self.plates = plates.sorted { $0.weight > $1.weight }
        self.light = light
        self.hasLand = hasLand
    }

    public var body: some View {
        ZStack {
            if hasLand {
                Landscape(
                    light: light, stage: .init(foot: BentBarShape.foot, up: 30, radius: 48))
            }
            Arriving { progress in
                Canvas { context, size in
                    let sizes = plates.map { WeightPlate.sizes[$0.size] }
                    let shape = BentBarShape(size: size, plates: sizes.map { ($0.radius, $0.thickness) })
                    BentBarPainter(shape: shape, inks: plates.map { .init($0.color) }, light: light, progress: progress)
                        .paint(in: context)
                }
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }
}

private struct BentBarPainter {
    let shape: BentBarShape
    let inks: [PlateSlab.Inks]
    let light: TrailLight
    let progress: Double

    /// How bent it is: a share for each pair that is on, and a little give as the last one settles.
    private var bend: CGFloat {
        let count = shape.plates.count
        let on = (0..<count).reduce(0) { $0 + Turns.share($1, of: count, at: progress) } / Double(max(count, 1))
        return CGFloat(on + max(0, progress - 1) * 2.5)
    }

    func paint(in context: GraphicsContext) {
        var context = context
        context.translateBy(x: shape.size.width / 2, y: 0)
        // The bar stands on the ground at any size.
        context.translateBy(x: 0, y: shape.ground)
        context.scaleBy(x: shape.scale, y: shape.scale)
        context.translateBy(x: 0, y: -shape.ground)
        let bend = bend
        for side in [-1, 1] as [CGFloat] { upright(side, in: context) }
        RodPainter(light: light, width: 5).paint(
            across: -BentBarShape.half...BentBarShape.half, grip: -30...30,
            line: { shape.bar + shape.dip(at: $0, bend: bend) }, in: context)
        for side in [-1, 1] as [CGFloat] {
            part(at: BentBarShape.collar, side, in: context) {
                PlateSlab(width: 5, height: 11, inks: .init(light.steel.face)).paint(in: $0)
            }
            for (place, plate) in shape.plates.enumerated() {
                let share = Turns.share(place, of: shape.plates.count, at: progress)
                guard share > 0 else { continue }
                let away = CGFloat((1 - share) * (1 - share)) * 70
                part(at: plate.out + away, side, in: context) {
                    PlateSlab(width: plate.width, height: plate.height, inks: inks[place]).paint(in: $0)
                }
            }
            if progress >= 1 || shape.plates.isEmpty {
                part(at: shape.clip, side, in: context) {
                    PlateSlab(width: 5.5, height: 14, inks: .clip).paint(in: $0)
                }
            }
            hook(side, in: context)
        }
    }

    /// Draws something on the bar, turned as far as the bar is there.
    private func part(
        at out: CGFloat, _ side: CGFloat, in context: GraphicsContext, paint: (GraphicsContext) -> Void
    ) {
        let bend = bend
        var placed = context
        placed.translateBy(x: side * out, y: shape.bar + shape.dip(at: out, bend: bend))
        placed.rotate(by: .radians(shape.turn(at: side * out, bend: bend)))
        paint(placed)
    }

    /// One post of the rack, with holes up it and a foot.
    private func upright(_ side: CGFloat, in context: GraphicsContext) {
        let (x, top) = (side * BentBarShape.hooks, shape.bar - 15)
        let rim = light.near.shade.mix(with: light.rim, by: 0.35)
        context.fill(
            Path(roundedRect: CGRect(x: x - 4.5, y: top, width: 9, height: shape.ground - top + 1), cornerRadius: 1.6),
            with: .color(light.line))
        context.fill(
            Path(CGRect(x: x - 3.6, y: top + 2, width: 1.2, height: shape.ground - top - 3)), with: .color(rim))
        for y in stride(from: top + 6, to: shape.ground - 3, by: 8) {
            context.fill(Path(ellipseIn: CGRect(center: CGPoint(x: x + 0.8, y: y), radius: 1.15)), with: .color(rim))
        }
        let foot = CGRect(x: x - 13, y: shape.ground - 1, width: 26, height: 4.5)
        context.fill(Path(roundedRect: foot, cornerRadius: 1.8), with: .color(light.line))
        context.fill(Path(CGRect(x: foot.minX + 1, y: foot.minY + 0.4, width: 24, height: 1)), with: .color(rim))
    }

    /// The hook the bar rests in, in front of it.
    private func hook(_ side: CGFloat, in context: GraphicsContext) {
        let x = side * BentBarShape.hooks
        let line = Path { path in
            path.addLines([
                CGPoint(x: x - 6, y: shape.bar - 3), CGPoint(x: x - 6, y: shape.bar + 6.5),
                CGPoint(x: x + 6, y: shape.bar + 6.5), CGPoint(x: x + 6, y: shape.bar - 6),
            ])
        }
        context.stroke(
            line, with: .color(light.line), style: StrokeStyle(lineWidth: 3.6, lineCap: .round, lineJoin: .round))
    }
}

#Preview {
    VStack {
        BentBar(plates: [45, 45, 10].map { WeightPlate($0, metric: false) }, light: .day)
        BentBar(plates: [45].map { WeightPlate($0, metric: false) }, light: .dusk)
        BentBar(plates: [20, 20, 20, 10, 2.5].map { WeightPlate($0, metric: true) }, light: .night)
        BentBar(plates: [], light: .day)
    }
    .frame(height: 640)
}
