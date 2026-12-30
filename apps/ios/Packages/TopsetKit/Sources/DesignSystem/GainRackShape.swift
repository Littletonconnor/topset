import CoreGraphics

/// Where a rack of stamped plates puts its shelves and plates.
nonisolated struct GainRackShape: Equatable {
    let width: CGFloat
    let count: Int

    /// This many plates stand on two shelves.
    static let splitsFrom = 4
    /// Room for a name on two lines.
    static let front: CGFloat = 35
    private static let margin: CGFloat = 24
    private static let post: CGFloat = 5
    private static let largest: CGFloat = 54
    /// The posts stand this much over the plates, and the shelf's lip and foot take the rest.
    private static let above: CGFloat = 8
    private static let foot: CGFloat = 8

    /// Two shelves of the plates four abreast have room for.
    static let tall: CGFloat = 2 * shelfHeight(radius: 38) + above + foot
    static let short: CGFloat = shelfHeight(radius: largest) + above + foot

    private static func shelfHeight(radius: CGFloat) -> CGFloat { radius * 2 + front + 11 }

    /// How many plates each shelf has, the fuller one on top.
    var shelves: [Int] {
        guard count >= Self.splitsFrom else { return [count].filter { $0 > 0 } }
        return [(count + 1) / 2, count / 2]
    }

    /// One size for them all.
    var radius: CGFloat {
        let abreast = CGFloat(max(shelves.first ?? 1, 1))
        let room = max(width - (Self.margin + Self.post) * 2, 0) / abreast
        return min(room / 2 - 3, shelves.count > 1 ? 38 : Self.largest)
    }

    var step: CGFloat { Self.shelfHeight(radius: radius) }
    /// How tall the rack itself stands.
    var height: CGFloat { CGFloat(shelves.count) * step + Self.above + Self.foot }

    /// How far down the top of a shelf is, where its plates stand.
    func top(_ shelf: Int) -> CGFloat { Self.above + CGFloat(shelf + 1) * step - Self.front - 6 }

    /// Where a plate is: its shelf, the middle of its place across and the room it has.
    func place(_ index: Int) -> (shelf: Int, across: CGFloat, column: CGFloat) {
        let first = shelves.first ?? 0
        let shelf = index < first ? 0 : 1
        let on = shelves.indices.contains(shelf) ? shelves[shelf] : 1
        let column = max(width - (Self.margin + Self.post) * 2, 0) / CGFloat(max(on, 1))
        let place = CGFloat(index - (shelf == 0 ? 0 : first))
        return (shelf, Self.margin + Self.post + column * (place + 0.5), column)
    }
}
