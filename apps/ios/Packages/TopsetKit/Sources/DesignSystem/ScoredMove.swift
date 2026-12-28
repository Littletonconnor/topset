import SwiftUI

/// Someone's number on the scoreboard: "64", or "7:42" for a mile.
public struct BoardScore: Identifiable, Equatable, Sendable {
    public let id: String
    public let text: String
    /// How much of what everyone is getting to they have done, from 0 to 1; nil when there is no such number.
    public let share: Double?
    /// They got there first, so their card is gold.
    public let isWinner: Bool

    public init(id: String, text: String, share: Double? = nil, isWinner: Bool = false) {
        self.id = id
        self.text = text
        self.share = share
        self.isWinner = isWinner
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
    private let notches: Int
    private let plate: WeightPlate?
    private let light: TrailLight
    private let place: PicturePlace
    private let face: (String, CGFloat) -> Face
    /// The marks on the plate in the sky light up.
    @State private var appeared = false
    @Environment(\.isSettled) private var isSettled

    /// - Parameters:
    ///   - exerciseID: a catalog slug such as "push-up".
    ///   - scores: from the left; empty for the move alone.
    ///   - me: whose number is on blue.
    ///   - notches: a mark on the plate in the sky for each rep to do; 0 for a plain one.
    ///   - plate: what is on the bar in the drawing; nil leaves it as drawn.
    ///   - face: a person's round picture at the size it's given.
    public init(
        _ exerciseID: String, scores: [BoardScore] = [], me: String? = nil, isOnTrack: Bool = false,
        notches: Int = 0, plate: WeightPlate? = nil, light: TrailLight, place: PicturePlace = .card,
        @ViewBuilder face: @escaping (String, CGFloat) -> Face
    ) {
        self.exerciseID = exerciseID
        self.scores = scores
        self.me = me
        self.isOnTrack = isOnTrack
        self.notches = notches
        self.plate = plate
        self.light = light
        self.place = place
        self.face = face
    }

    /// How many of them have, from 0 to 1.
    private var counted: Double { appeared || isSettled ? 1 : 0 }

    public var body: some View {
        let drawing = ExerciseIconMap.drawing(for: exerciseID)
        GeometryReader { proxy in
            let shape = ScoredMoveShape(
                room: PictureRoom(proxy.size, place: place), scores: scores.count, isOnTrack: isOnTrack,
                feet: DrawingFeet.height(of: drawing), hasMarks: scores.contains { $0.share != nil })
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    FieldPainter(size: size, light: light, horizon: shape.horizon, sun: shape.sun).paint(in: context)
                    if let track = shape.track { TrackPainter(track: track, light: light).paint(in: context) }
                    if let board = shape.board { ScoreboardPainter(board: board, light: light).paint(in: context) }
                    LandPainter(size: size, light: light, sun: .zero).grain(in: context)
                }
                if notches > 0 { PlateNotches(sun: shape.sun, count: notches, lit: counted) }
                if let layout = shape.lifter {
                    LitLifter(drawing: drawing, light: light, layout: layout)
                    if let plate { onBar(plate, drawing: drawing, layout: layout) }
                }
                if let board = shape.board { numbers(on: board) }
            }
        }
        .clipped()
        .motion(.weight, value: counted)
        .onAppear { appeared = true }
        .accessibilityHidden(true)
    }

    /// The drawing's own plates, with the weight on them.
    private func onBar(_ plate: WeightPlate, drawing: String, layout: LiftSceneLayout) -> some View {
        Canvas { context, _ in
            let place = layout.place(feet: DrawingFeet.height(of: drawing))
            for held in DrawingPlate.held[drawing] ?? [] where held.isClear {
                BumperFace(color: plate.color.fill, letters: plate.letters, ink: plate.color.ink, light: light)
                    .paint(
                        at: CGPoint(
                            x: place.width + held.x * layout.figure, y: place.height + held.y * layout.figure),
                        radius: held.radius * layout.figure, in: context)
            }
        }
    }

    private func numbers(on board: ScoreboardShape) -> some View {
        ForEach(Array(scores.enumerated()), id: \.element.id) { index, score in
            let card = board.card(index)
            let (over, under) = (FlipCard.over * board.unit, FlipCard.under * board.unit)
            FlipCard(score: score, mine: score.id == me, board: board, light: light)
                .frame(width: card.width, height: card.height + over + under)
                .position(x: card.midX, y: card.midY + (under - over) / 2)
            TrailPin(light: light, faceSize: board.faceSize, mine: score.id == me) { face(score.id, board.faceSize) }
                .position(
                    TrailPin<Face>.middle(
                        tip: CGPoint(x: card.midX, y: card.minY - 17 * board.unit), faceSize: board.faceSize))
        }
    }
}

extension ScoredMove where Face == EmptyView {
    /// The move alone, with nobody's score.
    public init(_ exerciseID: String, notches: Int = 0, light: TrailLight, place: PicturePlace = .card) {
        self.init(exerciseID, notches: notches, light: light, place: place) { _, _ in EmptyView() }
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        ScoredMove("push-up", light: .day, place: .underWords(height: 140)).frame(width: 224, height: 212)
        ScoredMove(
            "push-up", scores: [.init(id: "a", text: "64", share: 0.64), .init(id: "b", text: "51", share: 0.51)],
            me: "a", light: .day, place: .screen(covered: 120, words: 60)
        ) { _, size in Circle().fill(Palette.plateRed).frame(width: size, height: size) }
    }
}
