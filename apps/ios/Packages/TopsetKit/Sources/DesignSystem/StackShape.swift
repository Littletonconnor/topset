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
    /// The weeks each phase holds, for a program of several: a gap stands between two.
    var phases: [Int] = []

    static let margin: CGFloat = 12
    /// The room between two phases.
    static let phaseGap: CGFloat = 16

    /// The room a week's number takes.
    static let number: CGFloat = 24

    /// Whether a week shows its number: each one where they fit side by side, and every second or fifth in a long
    /// program, always with the week shown and never against it.
    func numbers(_ week: Int, beside shown: Int?) -> Bool {
        if week == shown { return true }
        // Two digits are a little narrower than the round behind the week shown.
        guard column < Self.number - 3 else { return true }
        let step = column * 2 >= Self.number ? 2 : 5
        guard (week - 1).isMultiple(of: step) else { return false }
        return shown.map { CGFloat(abs(week - $0)) * column >= Self.number } ?? true
    }

    /// The line the pins stand on.
    var ground: CGFloat { size.height - foot }

    /// The width a week has for its stack, its number and a tap.
    var column: CGFloat {
        let gaps = Self.phaseGap * CGFloat(max(phases.count - 1, 0))
        return max(size.width - 2 * Self.margin - gaps, 0) / CGFloat(max(weeks, 1))
    }

    /// The middle of a week's pin: week 1 is 1.
    func across(_ week: Int) -> CGFloat {
        Self.margin + column * (CGFloat(week) - 0.5) + Self.phaseGap * CGFloat(phase(of: week))
    }

    /// How many phases end before a week.
    private func phase(of week: Int) -> Int {
        var last = 0
        return phases.dropLast().count { weeks in
            last += weeks
            return week > last
        }
    }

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
