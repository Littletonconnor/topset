import SwiftUI

/// Someone's bar on the rack.
public struct RaisedBar: Identifiable, Equatable, Sendable {
    public let id: String
    public let color: PlateColor
    /// In percent since the start.
    public let gain: Double

    public init(id: String, color: PlateColor, gain: Double) {
        self.id = id
        self.color = color
        self.gain = gain
    }
}

/// Everyone's bar on one rack in front of the plate in the sky, each up a hole
/// for every half percent they have gained, with its lifter's face standing on
/// it. Percent only, so nobody's weight shows. It says nothing to VoiceOver: the words beside it do.
public struct RaisedBars<Face: View>: View {
    private let bars: [RaisedBar]
    private let highest: Double
    private let me: String?
    private let light: TrailLight
    private let place: PicturePlace
    private let face: (String, CGFloat) -> Face

    /// - Parameters:
    ///   - highest: the biggest gain the rack is drawn for, so it keeps its holes while bars go up.
    ///   - me: whose pin has the blue ring.
    ///   - face: a person's round picture at the size it's given.
    public init(
        bars: [RaisedBar], highest: Double, me: String?, light: TrailLight, place: PicturePlace = .card,
        @ViewBuilder face: @escaping (String, CGFloat) -> Face
    ) {
        // The lowest first, so its pin is on the left and higher bars are drawn over it.
        self.bars = bars.sorted { ($0.gain, $0.id == me ? 1 : 0, $0.id) < ($1.gain, $1.id == me ? 1 : 0, $1.id) }
        self.highest = highest
        self.me = me
        self.light = light
        self.place = place
        self.face = face
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = RaisedBarShape(
                highest: highest, count: bars.count, room: PictureRoom(proxy.size, place: place))
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    FieldPainter(size: size, light: light, horizon: shape.floor - 1, sun: shape.sun).paint(in: context)
                    RaisedBarPainter(shape: shape, light: light).rack(in: context)
                    LandPainter(size: size, light: light, sun: .zero).grain(in: context)
                }
                labels(on: shape)
                ForEach(bars) { bar in
                    Canvas { context, size in
                        RaisedBarPainter(shape: shape, light: light).bar(bar.color, in: size, context)
                    }
                    .frame(width: shape.reach * 2, height: 70 * shape.unit)
                    .position(x: shape.middle, y: shape.height(bar.gain))
                }
                ForEach(Array(bars.enumerated()), id: \.element.id) { index, bar in
                    let tip = CGPoint(x: shape.pin(index), y: shape.height(bar.gain) - 2.5 * shape.unit)
                    TrailPin(light: light, faceSize: shape.faceSize, mine: bar.id == me) {
                        face(bar.id, shape.faceSize)
                    }
                    .position(TrailPin<Face>.middle(tip: tip, faceSize: shape.faceSize))
                }
            }
        }
        .clipped()
        .motion(.layout, value: bars)
        .accessibilityHidden(true)
    }

    private func labels(on shape: RaisedBarShape) -> some View {
        ForEach(shape.labels, id: \.self) { percent in
            Text(verbatim: percent == 0 ? String(localized: "Start") : "+\(percent)%")
                .font(.topsetFootnote.weight(.semibold))
                .inFixedShape()
                .foregroundStyle(light.ink)
                .frame(width: 60, alignment: .trailing)
                .position(x: shape.room.size.width - 14 - 30, y: shape.height(Double(percent)))
        }
    }
}

/// Draws the rack and one bar on it.
private struct RaisedBarPainter {
    let shape: RaisedBarShape
    let light: TrailLight

    func rack(in context: GraphicsContext) {
        let (size, unit, floor) = (shape.room.size, shape.unit, shape.floor)
        let ink = RackInks(light)
        // The gym's floor, over the front of the land.
        let mat: [Color] =
            light == .day
            ? [TrailLight.color(0xC9D3D6), TrailLight.color(0x8FA0A6)]
            : [light.line.mix(with: light.rim, by: 0.26), light.line.mix(with: .black, by: 0.25)]
        context.fill(
            Path(CGRect(x: 0, y: floor, width: size.width, height: size.height - floor)),
            with: LandPainter.down(mat, from: floor, to: size.height))
        context.fill(
            Path(CGRect(x: 0, y: floor - 2 * unit, width: size.width, height: 3 * unit)), with: .color(light.line))
        for x in [shape.middle - shape.half, shape.middle + shape.half] { upright(at: x, ink, in: context) }
        box(
            CGRect(
                x: shape.middle - shape.half - 7 * unit, y: shape.crown - 2 * unit, width: (shape.half + 7 * unit) * 2,
                height: 11 * unit), 4 * unit, ink.post, in: context)
    }

    private func upright(at x: CGFloat, _ ink: RackInks, in context: GraphicsContext) {
        let unit = shape.unit
        let post = CGRect(
            x: x - 7 * unit, y: shape.crown, width: 14 * unit, height: shape.floor - shape.crown + 4 * unit)
        context.fill(
            Path(roundedRect: post, cornerRadius: 3 * unit),
            with: .linearGradient(
                Gradient(colors: [
                    ink.post.mix(with: .white, by: 0.22), ink.post, ink.post.mix(with: .black, by: 0.3),
                ]), startPoint: CGPoint(x: post.minX, y: 0), endPoint: CGPoint(x: post.maxX, y: 0)))
        for hole in shape.holes {
            context.fill(
                Path(ellipseIn: CGRect(center: CGPoint(x: x, y: hole.height), radius: 2.4 * unit)),
                with: .color(.white.opacity(hole.isWhole ? 0.95 : 0.45)))
        }
        box(
            CGRect(x: x - 22 * unit, y: shape.floor + unit, width: 44 * unit, height: 7 * unit), 3 * unit, ink.post,
            in: context)
    }

    /// A bar across the middle of `size`, on its two hooks.
    func bar(_ color: PlateColor, in size: CGSize, _ context: GraphicsContext) {
        let (unit, middle) = (shape.unit, CGPoint(x: size.width / 2, y: size.height / 2))
        for side in [CGFloat(-1), 1] {
            box(
                CGRect(
                    x: middle.x + side * shape.half - 9 * unit, y: middle.y + unit, width: 18 * unit, height: 6 * unit),
                2 * unit, PlateColor.yellow.fill, in: context)
        }
        let rod = CGRect(x: 0, y: middle.y - 2.6 * unit, width: size.width, height: 5.2 * unit)
        context.fill(
            Path(roundedRect: rod, cornerRadius: 2 * unit),
            with: LandPainter.down([light.steel.bright, light.steel.dark], from: rod.minY, to: rod.maxY))
        // From the end in: how far, half its height, and how thick.
        let plates: [(from: CGFloat, half: CGFloat, thick: CGFloat)] = [(11.5, 21, 8), (22, 31, 11), (34, 31, 11)]
        for side in [CGFloat(-1), 1] {
            for plate in plates {
                let x = middle.x + side * (shape.reach - plate.from * unit)
                disc(
                    CGRect(
                        x: x - plate.thick * unit / 2, y: middle.y - plate.half * unit, width: plate.thick * unit,
                        height: plate.half * 2 * unit), color.fill, in: context)
            }
        }
    }

    /// A plate from the side, lit from above.
    private func disc(_ rect: CGRect, _ color: Color, in context: GraphicsContext) {
        let shape = Path(roundedRect: rect, cornerRadius: 3.4 * self.shape.unit)
        context.fill(
            shape,
            with: LandPainter.down(
                [color.mix(with: .white, by: 0.4), color, color.mix(with: .black, by: 0.35)], from: rect.minY,
                to: rect.maxY))
        context.stroke(shape, with: .color(light.line.opacity(0.55)), lineWidth: 0.9 * self.shape.unit)
    }

    private func box(_ rect: CGRect, _ radius: CGFloat, _ color: Color, in context: GraphicsContext) {
        context.fill(Path(roundedRect: rect, cornerRadius: radius), with: .color(color))
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        ForEach([PicturePlace.card, .screen(covered: 180, words: 60)], id: \.self) { place in
            RaisedBars(
                bars: [
                    .init(id: "a", color: .blue, gain: 3.2), .init(id: "b", color: .red, gain: 1.9),
                    .init(id: "c", color: .green, gain: 0.3),
                ], highest: 3.2, me: "a", light: .day, place: place
            ) { _, size in Circle().fill(Palette.plateRed).frame(width: size, height: size) }
            .frame(maxHeight: place == .card ? 150 : .infinity)
        }
    }
}
