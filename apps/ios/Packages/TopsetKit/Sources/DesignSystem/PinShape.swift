import CoreGraphics

/// Where the pins of a week, their plates and the faces under them stand in their picture.
struct PinShape: Equatable {
    let size: CGSize
    let pins: Int
    /// The most workouts anyone has in their week.
    let places: Int
    /// Where the words over the sky end.
    var top: CGFloat = 0
    /// Where the panel or the button over the ground starts, from the bottom.
    var covered: CGFloat = 0
    /// The room the faces and names take on the ground; 0 without them.
    var people: CGFloat = 0

    private static let margin: CGFloat = 20
    private static let gap: CGFloat = 12
    /// The least ground under the pins, so they stand on something.
    private static let foreground: CGFloat = 22

    /// The line the pins stand on.
    var ground: CGFloat { size.height - covered - max(people + Space.s3, Self.foreground) }

    /// The width a person has for their pin, their face and their name.
    var column: CGFloat { max(size.width - 2 * Self.margin, 0) / CGFloat(max(pins, 1)) }

    /// The middle of a person's pin, from the first.
    func across(_ pin: Int) -> CGFloat { Self.margin + column * (CGFloat(pin) + 0.5) }

    /// One plate lying flat: as thick as the sky leaves room for, up to what still looks like a plate.
    var plate: CGSize {
        let room = max(ground - top - 30, 0) / CGFloat(max(places, 1))
        let width = min(column - Self.gap, 166)
        return CGSize(width: max(width, 1), height: max(min(room, width * 0.5, 76), 4))
    }

    /// Whether a workout's name goes on two lines: with three or four people the plates are narrow.
    var isNarrow: Bool { plate.width < 120 }

    /// The rod's top, a little above a full pin.
    var tip: CGFloat { ground - 5 - plate.height * CGFloat(places) - 14 }

    /// A plate, or the empty place for one, `place` 0 at the foot.
    func plate(pin: Int, place: Int) -> CGRect {
        CGRect(
            x: across(pin) - plate.width / 2, y: ground - 5 - plate.height * CGFloat(place + 1) + 1, width: plate.width,
            height: max(plate.height - 2, 1))
    }

    /// The plate's corners: round enough to read as rubber, never a pill.
    var corner: CGFloat { min(16, plate.height * 0.3) }
}
