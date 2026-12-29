import CoreGraphics

/// Where a rack's posts, shelves and kettlebells go.
struct KettlebellRackShape: Equatable {
    let width: CGFloat
    let shelves: Int
    /// A face stands at the start of each shelf.
    let hasFaces: Bool

    /// From one shelf to the next.
    static let step: CGFloat = 56
    /// The front of a shelf, where its words are.
    static let front: CGFloat = 19
    /// From the page's edge to a post.
    static let margin: CGFloat = 24
    static let face: CGFloat = 32
    /// The widest gap between two kettlebells.
    private static let apart: CGFloat = 25

    var height: CGFloat { CGFloat(shelves) * Self.step + Self.above }
    /// The posts stand a little over the top shelf's kettlebells.
    static let above: CGFloat = 6

    /// How far down the top of a shelf is, where its kettlebells stand.
    func top(_ shelf: Int) -> CGFloat { Self.above + CGFloat(shelf + 1) * Self.step - Self.front - 6 }

    /// Where on its shelf each kettlebell stands. They close up rather than run off the end.
    func bells(_ count: Int) -> [CGFloat] {
        guard count > 0 else { return [] }
        let start = Self.margin + 11 + (hasFaces ? Self.face + Space.s2 : 0)
        let step = min(Self.apart, (width - Self.margin - 11 - start) / CGFloat(count))
        return (0..<count).map { start + step * (CGFloat($0) + 0.5) }
    }
}
