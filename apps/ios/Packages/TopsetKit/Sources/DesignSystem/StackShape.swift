import CoreGraphics

/// Where a block's pins and plates stand in their picture.
struct StackShape: Equatable {
    let size: CGSize
    let weeks: Int
    /// The plates a full week holds.
    let planned: Int
    /// How much of the height a full stack may take: less under more words.
    var share: CGFloat = 0.38
    /// The room under the pins for the week numbers.
    var foot: CGFloat = 46

    static let margin: CGFloat = 12

    /// The line the pins stand on.
    var ground: CGFloat { size.height - foot }

    /// The width a week has for its stack, its number and a tap.
    var column: CGFloat { max(size.width - 2 * Self.margin, 0) / CGFloat(max(weeks, 1)) }

    /// The middle of a week's pin: week 1 is 1.
    func across(_ week: Int) -> CGFloat { Self.margin + column * (CGFloat(week) - 0.5) }

    /// One plate, lying flat. A full stack stays clear of the words over it.
    var plate: CGSize {
        CGSize(width: min(column * 0.8, 52), height: min(18, size.height * share / CGFloat(max(planned, 1))))
    }

    /// A pin's top: a little above a full stack.
    var top: CGFloat { pinTop(over: planned) }

    /// The top of a pin only as tall as the plates on it.
    func pinTop(over plates: Int) -> CGFloat { stackTop(plates) - 5 }

    /// A plate on a week's pin, `place` 0 at the foot. An easy week's is smaller.
    func plate(week: Int, place: Int, easy: Bool) -> CGRect {
        let width = plate.width * (easy ? 0.7 : 1)
        return CGRect(
            x: across(week) - width / 2, y: ground - 3 - plate.height * CGFloat(place + 1) + 0.7, width: width,
            height: max(plate.height - 1.4, 1))
    }

    /// The middle of a word over a stack, clear of its pin.
    func tagHeight(over plates: Int) -> CGFloat { pinTop(over: plates) - 10 }

    /// The middle of a runner on the ground, or on top of the day's plates and its word.
    func runnerHeight(over plates: Int) -> CGFloat { stackTop(plates) - (plates == 0 ? 18 : 47) }

    private func stackTop(_ plates: Int) -> CGFloat { ground - 3 - plate.height * CGFloat(min(plates, planned)) }
}
