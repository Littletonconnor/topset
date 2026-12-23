import CoreGraphics

/// Which way a page was last scrolled, read from where it is: the same rule
/// the tab bar shrinks and grows by. A class, so following a scroll never
/// redraws the page.
nonisolated final class PageDrag {
    /// How far down the page is, and the furthest it goes.
    struct Place: Equatable, Sendable {
        let offset: CGFloat
        let end: CGFloat
    }

    /// Movement smaller than this is a finger resting, not a scroll.
    static let slack: CGFloat = 10
    /// A page that barely scrolls never shrinks the tab bar.
    static let shortest: CGFloat = 60

    private var down = false
    /// The furthest point of the scroll under way; turning back is measured
    /// from it. Nil until the first place is read, which may be mid-page.
    private var turn: CGFloat?

    /// Whether the last scroll went down. Always false at the top, and the
    /// bounce past the bottom doesn't count as turning back.
    func isDown(at place: Place) -> Bool {
        guard place.end >= Self.shortest, place.offset > 0 else {
            down = false
            turn = 0
            return false
        }
        let offset = min(place.offset, place.end)
        let furthest = down ? max(turn ?? offset, offset) : min(turn ?? offset, offset)
        if abs(offset - furthest) > Self.slack {
            down.toggle()
            turn = offset
        } else {
            turn = furthest
        }
        return down
    }
}
