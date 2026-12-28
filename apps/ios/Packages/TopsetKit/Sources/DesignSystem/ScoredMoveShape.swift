import CoreGraphics

/// Where the lifter, the track and the scoreboard go. A card is too low for
/// a lifter under a board, so there the board stands alone.
struct ScoredMoveShape: Equatable {
    let horizon: CGFloat
    /// The plate in the sky.
    let sun: CGRect
    /// Where the lifter is and how large; nil when the board needs the room.
    let lifter: LiftSceneLayout?
    /// The strip of track under a runner.
    let track: CGRect?
    let board: ScoreboardShape?

    /// The largest a drawing gets, and a runner, who is tall for their drawing.
    private static let largest: CGFloat = 330
    private static let tallestRunner: CGFloat = 240
    /// Under this, a board and a lifter don't both fit.
    private static let roomForBoth: CGFloat = 330

    /// - Parameters:
    ///   - feet: how far down the drawing the lifter's feet are, 0 to 1.
    ///   - hasMarks: a row of marks under the cards fills on the way to a number.
    init(room: PictureRoom, scores: Int, isOnTrack: Bool, feet: CGFloat, hasMarks: Bool = false) {
        let size = room.size
        // As low as `LiftSceneLayout` lets anyone stand.
        let ground = min(room.foot - room.height * (room.isCard ? 0.07 : 0.14), size.height * 0.93)
        let board = scores > 0 ? ScoreboardShape(room: room, count: scores, hasMarks: hasMarks) : nil
        let hasLifter = board == nil || (!room.isCard && room.height > Self.roomForBoth)
        // From the feet up to the board, or most of the way to the words.
        let above = board.map { $0.frame.maxY + 10 } ?? room.down(room.isCard ? 0.02 : 0.16)
        let tallest = min(
            isOnTrack ? Self.tallestRunner : Self.largest, size.width * 0.72, (ground - above) / max(feet, 0.1))
        let layout = LiftSceneLayout(
            size: size, across: 0.5, share: 1, clear: size.height - ground, tallest: tallest)
        lifter = hasLifter ? layout : nil
        let depth = room.isCard ? room.height * 0.24 : min(100, room.height * 0.18)
        track =
            isOnTrack && hasLifter
            ? CGRect(x: 0, y: ground - depth * 0.66, width: size.width, height: depth) : nil
        self.board = board?.standing(on: hasLifter ? nil : ground)
        let line = hasLifter ? min(ground - layout.figure * 0.3, (track?.minY ?? ground) - 6) : room.down(0.78)
        horizon = line
        if let board {
            let radius = min(165, room.height * (hasLifter ? 0.26 : 0.42))
            sun = CGRect(center: CGPoint(x: size.width / 2, y: board.frame.maxY - radius * 0.16), radius: radius)
        } else {
            let radius = min(150, room.height * 0.4)
            sun = CGRect(center: CGPoint(x: size.width / 2, y: line - radius * 0.25), radius: radius)
        }
    }
}

/// A flip board with a card for each person.
struct ScoreboardShape: Equatable {
    let count: Int
    let hasMarks: Bool
    /// One of the picture's own points: a card is 92 of them tall.
    let unit: CGFloat
    let frame: CGRect
    let faceSize: CGFloat
    /// How far its legs go down.
    var legs: CGFloat

    private static let card = CGSize(width: 104, height: 92)
    private static let (gap, edge): (CGFloat, CGFloat) = (14, 11)
    /// The marks along the foot, and the space over them.
    private static let marks: CGFloat = 13

    init(room: PictureRoom, count: Int, hasMarks: Bool = false) {
        self.count = count
        self.hasMarks = hasMarks
        let across = CGFloat(count) * Self.card.width + CGFloat(count - 1) * Self.gap + Self.edge * 2
        let face = min(46, room.height * (room.isCard ? 0.21 : 0.1))
        let pin = PinOutline.height(face: face)
        let tall = Self.card.height + Self.edge * 2 + (hasMarks ? Self.marks : 0)
        // The board, the rings over it and the pins, with a little land under it on a card.
        let left = room.isCard ? room.height * 0.88 - pin : room.height * 0.27
        unit = min(1.05, left / (tall + 14), (room.size.width - 32) / across)
        faceSize = face
        let top = room.top + pin + 17 * unit + (room.isCard ? 2 : 8)
        frame = CGRect(
            x: (room.size.width - across * unit) / 2, y: top - Self.edge * unit, width: across * unit,
            height: tall * unit)
        legs = 34 * unit
    }

    /// With its legs down to the ground; nil leaves them as they are, behind a lifter.
    func standing(on ground: CGFloat?) -> ScoreboardShape {
        var board = self
        if let ground { board.legs = max(4, ground - frame.maxY) }
        return board
    }

    func card(_ index: Int) -> CGRect {
        CGRect(
            x: frame.minX + (Self.edge + CGFloat(index) * (Self.card.width + Self.gap)) * unit,
            y: frame.minY + Self.edge * unit, width: Self.card.width * unit, height: Self.card.height * unit)
    }
}
