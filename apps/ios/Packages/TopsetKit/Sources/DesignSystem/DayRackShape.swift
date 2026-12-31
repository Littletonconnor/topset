import CoreGraphics

/// Where a rack of days puts its beam, its shelves and its columns.
nonisolated struct DayRackShape: Equatable {
    let width: CGFloat
    let columns: Int
    let shelves: Int
    let hasFaces: Bool

    /// The beam the days are named on.
    static let beam: CGFloat = 21
    static let front: CGFloat = 18
    static let face: CGFloat = 30
    /// Over the beam.
    private static let above: CGFloat = 5
    private static let margin: CGFloat = 24
    /// The post's half, which the first and last columns stay clear of.
    private static let post: CGFloat = 5

    /// From one shelf to the next: a month of five or six weeks sits closer, to leave the page its room.
    var step: CGFloat { hasFaces || shelves <= 4 ? 52 : 46 }
    var height: CGFloat { Self.above + Self.beam + CGFloat(shelves) * step + 8 }

    /// The top of the beam's shelf, over its front.
    var beamTop: CGFloat { Self.above - 1 }

    /// How far down the top of a shelf is, where its things stand.
    func top(_ shelf: Int) -> CGFloat {
        Self.above + Self.beam + CGFloat(shelf + 1) * step - Self.front - 1
    }

    private var start: CGFloat { Self.margin + Self.post + (hasFaces ? 48 : 0) }

    /// The room a day has.
    var column: CGFloat { max(width - Self.margin - Self.post - start, 0) / CGFloat(max(columns, 1)) }

    /// The middle of a day.
    func across(_ day: Int) -> CGFloat { start + column * (CGFloat(day) + 0.5) }

    /// How large a thing is drawn: as tall as the shelf over it allows.
    func scale(_ item: RackItem) -> CGFloat {
        min((step - Self.front - 5) / item.tall, (column - 3) / item.apart, 1)
    }
}
