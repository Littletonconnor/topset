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
/// it. Percent only, or new bests for a hole each, so nobody's weight shows. It says nothing to VoiceOver: the words beside it do.
public struct RaisedBars<Face: View>: View {
    private let bars: [RaisedBar]
    private let highest: Double
    private let me: String?
    private let light: TrailLight
    private let place: PicturePlace
    private let countsHoles: Bool
    private let face: (String, CGFloat) -> Face

    /// - Parameters:
    ///   - highest: the biggest gain the rack is drawn for, so it keeps its holes while bars go up.
    ///   - me: whose pin has the blue ring.
    ///   - countsHoles: the numbers beside the rack count its holes, not percent.
    ///   - face: a person's round picture at the size it's given.
    public init(
        bars: [RaisedBar], highest: Double, me: String?, light: TrailLight, place: PicturePlace = .card,
        countsHoles: Bool = false, @ViewBuilder face: @escaping (String, CGFloat) -> Face
    ) {
        // The lowest first, so its pin is on the left and higher bars are drawn over it.
        self.bars = bars.sorted { ($0.gain, $0.id == me ? 1 : 0, $0.id) < ($1.gain, $1.id == me ? 1 : 0, $1.id) }
        self.highest = highest
        self.me = me
        self.light = light
        self.place = place
        self.countsHoles = countsHoles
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
                if let mine = bars.first(where: { $0.id == me }) {
                    PassedHoles(shape: shape, light: light, gain: mine.gain)
                }
                ForEach(bars) { bar in
                    ClimbingBar(shape: shape, light: light, color: bar.color, end: bar.gain, gain: bar.gain)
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
            Text(verbatim: RaisedBarShape.label(percent, countsHoles: countsHoles))
                .font(.topsetFootnote.weight(.semibold))
                .inFixedShape()
                .onGround(light)
                .frame(width: 60, alignment: .trailing)
                .position(x: shape.room.size.width - 14 - 30, y: shape.height(Double(percent)))
        }
    }
}

/// The holes the lifter's own bar has passed, lit as it goes up.
private struct PassedHoles: View, Animatable {
    let shape: RaisedBarShape
    let light: TrailLight
    var gain: Double

    var animatableData: Double {
        get { gain }
        set { gain = newValue }
    }

    var body: some View {
        Canvas { context, _ in RaisedBarPainter(shape: shape, light: light).passed(to: gain, in: context) }
    }
}

/// One bar on its way to its hole. Its ends hang back while it climbs, and level out as it lands.
private struct ClimbingBar: View, Animatable {
    let shape: RaisedBarShape
    let light: TrailLight
    let color: PlateColor
    /// Where it is going, in percent.
    let end: Double
    var gain: Double

    var animatableData: Double {
        get { gain }
        set { gain = newValue }
    }

    var body: some View {
        Canvas { context, size in
            RaisedBarPainter(shape: shape, light: light)
                .bar(color, whip: shape.whip(from: gain, to: end), in: size, context)
        }
        .frame(width: shape.reach * 2 + 4, height: 90 * shape.unit)
        .position(x: shape.middle, y: shape.height(gain))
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
