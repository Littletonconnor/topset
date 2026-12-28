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
                    LaneFill(shape: shape, lane: lane, mine: mine, minutes: runner.minutes)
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
                let end = shape.label(minutes, clearOf: runners.last?.minutes ?? 0)
                Text(verbatim: Self.label(Int(minutes)))
                    .font(.topsetFootnote.weight(.semibold))
                    .inFixedShape()
                    .onGround(light)
                    .frame(width: 70, alignment: .leading)
                    .position(x: min(end.x, shape.room.size.width - 56) + 35, y: end.y)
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
