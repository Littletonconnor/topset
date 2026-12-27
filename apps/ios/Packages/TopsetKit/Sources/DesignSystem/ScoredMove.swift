import SwiftUI

/// Someone's number on the scoreboard: "64", or "7:42" for a mile.
public struct BoardScore: Identifiable, Equatable, Sendable {
    public let id: String
    public let text: String

    public init(id: String, text: String) {
        self.id = id
        self.text = text
    }
}

/// Someone doing the move a challenge is on, on open land in front of the plate
/// in the sky, or on a running track. With scores, a gym's flip board stands behind
/// them with a card of numbers for each person, under their own face. It says nothing
/// to VoiceOver: the words beside it do.
public struct ScoredMove<Face: View>: View {
    private let exerciseID: String
    private let scores: [BoardScore]
    private let me: String?
    private let isOnTrack: Bool
    private let light: TrailLight
    private let place: PicturePlace
    private let face: (String, CGFloat) -> Face

    /// - Parameters:
    ///   - exerciseID: a catalog slug such as "push-up".
    ///   - scores: from the left; empty for the move alone.
    ///   - me: whose number is on blue.
    ///   - face: a person's round picture at the size it's given.
    public init(
        _ exerciseID: String, scores: [BoardScore] = [], me: String? = nil, isOnTrack: Bool = false,
        light: TrailLight, place: PicturePlace = .card, @ViewBuilder face: @escaping (String, CGFloat) -> Face
    ) {
        self.exerciseID = exerciseID
        self.scores = scores
        self.me = me
        self.isOnTrack = isOnTrack
        self.light = light
        self.place = place
        self.face = face
    }

    public var body: some View {
        let drawing = ExerciseIconMap.drawing(for: exerciseID)
        GeometryReader { proxy in
            let shape = ScoredMoveShape(
                room: PictureRoom(proxy.size, place: place), scores: scores.count, isOnTrack: isOnTrack,
                feet: DrawingFeet.height(of: drawing))
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    FieldPainter(size: size, light: light, horizon: shape.horizon, sun: shape.sun).paint(in: context)
                    if let track = shape.track { TrackPainter(track: track, light: light).paint(in: context) }
                    if let board = shape.board { ScoreboardPainter(board: board, light: light).paint(in: context) }
                    LandPainter(size: size, light: light, sun: .zero).grain(in: context)
                }
                if let layout = shape.lifter { LitLifter(drawing: drawing, light: light, layout: layout) }
                if let board = shape.board { numbers(on: board) }
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    private func numbers(on board: ScoreboardShape) -> some View {
        ForEach(Array(scores.enumerated()), id: \.element.id) { index, score in
            let card = board.card(index)
            FlipNumber(score.text, mine: score.id == me, size: card.size, line: light.line)
                .position(card.center)
            TrailPin(light: light, faceSize: board.faceSize, mine: score.id == me) { face(score.id, board.faceSize) }
                .position(
                    TrailPin<Face>.middle(
                        tip: CGPoint(x: card.midX, y: card.minY - 17 * board.unit), faceSize: board.faceSize))
        }
    }
}

extension ScoredMove where Face == EmptyView {
    /// The move alone, with nobody's score.
    public init(_ exerciseID: String, light: TrailLight, place: PicturePlace = .card) {
        self.init(exerciseID, light: light, place: place) { _, _ in EmptyView() }
    }
}

/// One card on the board: white on blue for the lifter, dark on white for everyone else.
private struct FlipNumber: View {
    let text: String
    let mine: Bool
    let size: CGSize
    let line: Color

    init(_ text: String, mine: Bool, size: CGSize, line: Color) {
        self.text = text
        self.mine = mine
        self.size = size
        self.line = line
    }

    var body: some View {
        Text(verbatim: text)
            .font(.system(size: size.height * 0.62, weight: .bold).monospacedDigit())
            .contentTransition(.numericText())
            .motion(.layout, value: text)
            .lineLimit(1)
            .minimumScaleFactor(0.4)
            .foregroundStyle(mine ? Color.white : TrailLight.color(0x12303C))
            .padding(.horizontal, size.width * 0.07)
            .frame(width: size.width, height: size.height)
            .overlay { Rectangle().fill(line.opacity(mine ? 0.35 : 0.2)).frame(height: 1.4) }
            .background(
                LinearGradient(
                    colors: mine
                        ? [Palette.accent.mix(with: .white, by: 0.14), Palette.accent]
                        : [.white, TrailLight.color(0xF1EEE4)], startPoint: .top, endPoint: .bottom),
                in: .rect(cornerRadius: size.height * 0.11))
    }
}

/// Draws the board's frame, its legs and the rings its cards hang from.
private struct ScoreboardPainter {
    let board: ScoreboardShape
    let light: TrailLight

    func paint(in context: GraphicsContext) {
        let (unit, frame) = (board.unit, board.frame)
        let ink = light.line.mix(with: light.near.shade, by: 0.35)
        for side in [CGFloat(-1), 1] {
            let leg = CGRect(
                x: frame.midX + side * frame.width * 0.34 - 3 * unit, y: frame.maxY - 4 * unit, width: 6 * unit,
                height: board.legs + 4 * unit)
            context.fill(Path(roundedRect: leg, cornerRadius: 2 * unit), with: .color(light.line))
        }
        var raised = context
        raised.addFilter(.shadow(color: light.shadow.opacity(0.4), radius: 10 * unit, y: 4 * unit))
        raised.fill(Path(roundedRect: frame, cornerRadius: 16 * unit), with: .color(ink))
        for index in 0..<board.count {
            let card = board.card(index)
            for across in [0.22, 0.78] {
                context.fill(
                    Path(
                        roundedRect: CGRect(
                            x: card.minX + card.width * across - 3 * unit, y: card.minY - 15 * unit, width: 6 * unit,
                            height: 18 * unit), cornerRadius: 3 * unit), with: .color(light.steel.bright))
            }
        }
    }
}

/// Draws a straight of the track from the side, with a chequered line to run through.
private struct TrackPainter {
    let track: CGRect
    let light: TrailLight

    func paint(in context: GraphicsContext) {
        context.fill(Path(track.insetBy(dx: 0, dy: -2)), with: .color(.white))
        context.fill(Path(track), with: LandPainter.down(light.clay, from: track.minY, to: track.maxY))
        for (share, line) in [(0.17, 1.4), (0.4, 2.0), (0.68, 2.6)] {
            context.fill(
                Path(CGRect(x: 0, y: track.minY + track.height * share, width: track.width, height: line)),
                with: .color(.white.opacity(0.9)))
        }
        finish(in: context)
    }

    /// Two rows of squares that grow toward your feet.
    private func finish(in context: GraphicsContext) {
        let (rows, wide) = (8, track.height * 0.13)
        let start = track.minX + track.width * 0.87
        let down = { (row: Int) -> CGFloat in
            let share = CGFloat(row) / CGFloat(rows)
            return share * share * 0.45 + share * 0.55
        }
        for column in 0..<2 {
            for row in 0..<rows {
                let (from, to) = (down(row), down(row + 1))
                let left = { (share: CGFloat) in start - track.height * 0.35 * share + CGFloat(column) * wide }
                context.fill(
                    LandPainter.shape([
                        CGPoint(x: left(from), y: track.minY + track.height * from),
                        CGPoint(x: left(from) + wide, y: track.minY + track.height * from),
                        CGPoint(x: left(to) + wide, y: track.minY + track.height * to),
                        CGPoint(x: left(to), y: track.minY + track.height * to),
                    ]), with: .color((row + column).isMultiple(of: 2) ? .white : TrailLight.color(0x14242C)))
            }
        }
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        ScoredMove("push-up", light: .day, place: .underWords(height: 140)).frame(width: 224, height: 212)
        ScoredMove(
            "outdoor-run", scores: [.init(id: "a", text: "7:42"), .init(id: "b", text: "7:58")], me: "b",
            isOnTrack: true, light: .day, place: .screen(covered: 120, words: 60)
        ) { _, size in Circle().fill(Palette.plateRed).frame(width: size, height: size) }
    }
}
