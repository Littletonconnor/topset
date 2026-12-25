import SwiftUI

/// Someone on the track, and the minutes they have done.
public struct LaneRunner: Identifiable, Equatable, Sendable {
    public let id: String
    public let minutes: Double

    public init(id: String, minutes: Double) {
        self.id = id
        self.minutes = minutes
    }
}

/// Minutes of any cardio as a running track: a lane each, filled as far as
/// they have gone, with a line for each half hour. It says nothing to VoiceOver: the words beside it do.
public struct LaneTrack<Face: View>: View {
    private let runners: [LaneRunner]
    /// Whoever is furthest first, so nearer faces are drawn in front.
    private let drawn: [(offset: Int, element: LaneRunner)]
    private let most: Double
    private let me: String?
    private let light: TrailLight
    private let place: PicturePlace
    private let face: (String, CGFloat) -> Face

    /// - Parameters:
    ///   - runners: in the order of their lanes.
    ///   - most: the most minutes the track is drawn for, so it stays still while people move along it.
    ///   - me: whose pin has the blue ring, and whose lane is blue.
    ///   - face: a person's round picture at the size it's given.
    public init(
        runners: [LaneRunner], most: Double, me: String?, light: TrailLight, place: PicturePlace = .card,
        @ViewBuilder face: @escaping (String, CGFloat) -> Face
    ) {
        self.runners = runners
        drawn = runners.enumerated().sorted { $0.element.minutes > $1.element.minutes }
        self.most = most
        self.me = me
        self.light = light
        self.place = place
        self.face = face
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = LaneShape(most: most, lanes: runners.count, room: PictureRoom(proxy.size, place: place))
            let lanes = Array(runners.enumerated())
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    FieldPainter(size: size, light: light, horizon: shape.horizon, sun: shape.sun).paint(in: context)
                    LanePainter(shape: shape, light: light).ground(in: context)
                }
                ForEach(lanes, id: \.element.id) { lane, runner in
                    let mine = runner.id == me
                    LaneFill(
                        shape: shape, lane: lane, color: mine ? Palette.accent : .white.opacity(0.3),
                        minutes: runner.minutes)
                }
                Canvas { context, size in
                    LanePainter(shape: shape, light: light).lines(in: context)
                    LandPainter(size: size, light: light, sun: .zero).grain(in: context)
                }
                labels(on: shape)
                ForEach(drawn, id: \.element.id) { lane, runner in
                    let size = shape.face(runner.minutes)
                    TrailPin(light: light, faceSize: size, mine: runner.id == me) { face(runner.id, size) }
                        .position(
                            TrailPin<Face>.middle(
                                tip: shape.point(CGFloat(lane) + 0.5, runner.minutes), faceSize: size))
                }
            }
        }
        .clipped()
        .motion(.layout, value: runners)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func labels(on shape: LaneShape) -> some View {
        if !shape.room.isCard {
            ForEach(shape.marks.dropFirst(), id: \.self) { minutes in
                let end = shape.point(CGFloat(shape.lanes), minutes)
                Text(verbatim: Self.label(Int(minutes)))
                    .font(.topsetFootnote.weight(.semibold))
                    .inFixedShape()
                    .foregroundStyle(.white)
                    .frame(width: 70, alignment: .leading)
                    .position(x: min(end.x + 9, shape.room.size.width - 44) + 35, y: end.y)
            }
        }
    }

    /// "30 min", "1 h", "1.5 h".
    static func label(_ minutes: Int) -> String {
        minutes < 60
            ? Duration.seconds(minutes * 60).formatted(.units(allowed: [.minutes], width: .abbreviated))
            : Duration.seconds(minutes * 60).formatted(
                .units(allowed: [.hours, .minutes], width: .narrow, maximumUnitCount: 2))
    }
}

/// One lane, from the start to where its runner is.
private struct LaneFill: View, Animatable {
    let shape: LaneShape
    let lane: Int
    let color: Color
    var minutes: Double

    var animatableData: Double {
        get { minutes }
        set { minutes = newValue }
    }

    var body: some View {
        LanePainter.band(shape, lanes: CGFloat(lane) + 0.06...CGFloat(lane) + 0.94, minutes: 0...max(0, minutes))
            .fill(color)
    }
}

/// Draws the track and its white lines.
private struct LanePainter {
    let shape: LaneShape
    let light: TrailLight

    static func band(_ shape: LaneShape, lanes: ClosedRange<CGFloat>, minutes: ClosedRange<Double>) -> Path {
        LandPainter.shape([
            shape.point(lanes.lowerBound, minutes.lowerBound), shape.point(lanes.upperBound, minutes.lowerBound),
            shape.point(lanes.upperBound, minutes.upperBound), shape.point(lanes.lowerBound, minutes.upperBound),
        ])
    }

    private var clay: [Color] {
        switch light {
        case .day: [TrailLight.color(0xE07A55), TrailLight.color(0xB9482F)]
        case .dusk: [TrailLight.color(0xD9577A), TrailLight.color(0x8A2C5E)]
        case .night: [TrailLight.color(0x4A6FC4), TrailLight.color(0x243C84)]
        }
    }

    func ground(in context: GraphicsContext) {
        let (lanes, whole) = (CGFloat(shape.lanes), shape.edge...shape.end)
        context.fill(Self.band(shape, lanes: -0.05...lanes + 0.05, minutes: whole), with: .color(.white))
        context.fill(
            Self.band(shape, lanes: 0...lanes, minutes: whole),
            with: LandPainter.down(clay, from: shape.point(0, shape.end).y, to: shape.room.size.height))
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

#Preview {
    VStack(spacing: Space.s4) {
        ForEach([PicturePlace.card, .screen(covered: 180, words: 60)], id: \.self) { place in
            LaneTrack(
                runners: [.init(id: "a", minutes: 95), .init(id: "b", minutes: 70), .init(id: "c", minutes: 20)],
                most: 95, me: "a", light: .dusk, place: place
            ) { _, size in Circle().fill(Palette.plateRed).frame(width: size, height: size) }
            .frame(maxHeight: place == .card ? 150 : .infinity)
        }
    }
}
