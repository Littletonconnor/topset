import SwiftUI

/// Where each piece of a gym stands: side by side in the middle, all of them smaller when they don't fit.
struct GymFloorShape {
    /// How much smaller everything is drawn.
    let scale: CGFloat
    /// Where each piece's own middle is.
    let places: [CGFloat]

    static let height: CGFloat = 176
    private static let margin: CGFloat = 8
    private static let gap: CGFloat = 14

    init(width: CGFloat, pieces: [GymFloor.Piece]) {
        let room = max(width - Self.margin * 2, 0)
        let whole = pieces.reduce(0) { $0 + $1.reach.left + $1.reach.right }
        let scale = min(1, room / max(whole, 1))
        self.scale = scale
        // Spread out over a page they don't fill, as far as looks like one gym.
        let gap = pieces.count > 1 ? min(max(room - whole * scale, 0) / CGFloat(pieces.count - 1), Self.gap * 2) : 0
        var left = (width - whole * scale - gap * CGFloat(max(pieces.count - 1, 0))) / 2
        places = pieces.map { piece in
            defer { left += (piece.reach.left + piece.reach.right) * scale + gap }
            return left + piece.reach.left * scale
        }
    }
}

extension GymFloor.Piece {
    /// How far it goes either side of its middle.
    var reach: (left: CGFloat, right: CGFloat) {
        switch self {
        case .cable: (36, 60)
        case .rack: (84, 84)
        case .bench: (48, 48)
        case .dumbbells: (58, 58)
        case .kettlebells: (36, 32)
        case .mat: (50, 50)
        }
    }
}
