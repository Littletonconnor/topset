import SwiftUI

/// Where each dumbbell stands: three shelves, the shorter ones lower down.
struct DumbbellRackShape {
    let width: CGFloat
    /// How many stand on each shelf.
    let shelves: [Int]

    static let margin: CGFloat = 24
    static let height: CGFloat = 184
    /// The most dumbbells with room for their weights; a gym with more shows every other one, or every third.
    static let most = 27

    init(width: CGFloat, count: Int) {
        self.width = width
        shelves = (0..<3).map { shelf in count / 3 + (shelf < count % 3 ? 1 : 0) }
    }

    /// The top of a shelf.
    static func top(_ shelf: Int) -> CGFloat { 34 + CGFloat(shelf) * 53 }

    private func step(_ count: Int) -> CGFloat { (width - Self.margin * 2 - 16) / CGFloat(max(count, 1)) }

    func across(_ place: Int, of count: Int) -> CGFloat {
        Self.margin + 8 + step(count) * (CGFloat(place) + 0.5)
    }

    /// Half a head: heavier ones are bigger, as far as the shelf has room.
    func radius(_ shelf: Int) -> CGFloat { min(15.5 + CGFloat(shelf) * 1.5, step(shelves.max() ?? 1) * 0.47) }
}
