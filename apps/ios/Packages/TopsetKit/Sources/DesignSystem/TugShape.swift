import CoreGraphics
import Foundation

/// Where everyone stands in a tug of war, and where the rope is. `unit` is one
/// point of the lifters' own picture, 170 points tall.
struct TugShape: Equatable {
    /// How many pull each way.
    let left: Int
    let right: Int
    let room: PictureRoom
    /// The line on the ground.
    let middle: CGFloat
    let ground: CGFloat
    let horizon: CGFloat
    let unit: CGFloat
    let faceSize: CGFloat
    let sun: CGRect

    /// How far everyone leans back, across for each point up.
    static let lean: CGFloat = 0.3
    /// From the ribbon to whoever is nearest, from them to the next, and how far a side is pulled at most, in units.
    private static let start: CGFloat = 82
    private static let apart: CGFloat = 52
    private static let range: CGFloat = 34
    /// Behind the last on a side: their lean, half their pin, and as far as they are ever pulled.
    private static let behind: CGFloat = 110
    /// From the ground to the top of a pin.
    private static let tall: CGFloat = 170

    init(left: Int, right: Int, room: PictureRoom) {
        self.left = left
        self.right = right
        self.room = room
        middle = room.size.width / 2
        ground = room.isCard ? room.foot * 0.93 : room.foot - min(90, room.height * 0.2)
        let most = max(left, right, 1)
        let reach = Self.start + CGFloat(most - 1) * Self.apart + Self.behind
        let fits = min((ground - room.top) / Self.tall, (middle - PinOutline.ring - 2) / reach)
        unit = min(fits, room.isCard ? room.size.height * 0.0046 : 1.05)
        horizon = room.isCard ? room.foot * 0.8 : ground - 88 * unit
        faceSize = (most > 1 ? Self.apart - 8 : 46) * unit
        let radius = room.isCard ? room.size.height * 0.36 : min(150, (horizon - room.top) * 0.6)
        sun = CGRect(center: CGPoint(x: middle, y: horizon - radius * 0.65), radius: radius)
    }

    /// How far the rope and everyone on it have moved, from -1 for all the way left to 1.
    func moved(_ pull: Double) -> CGFloat { CGFloat(min(max(pull, -1), 1)) * Self.range * unit }

    /// Where someone's feet are before anyone pulls, the nearest to the ribbon first.
    func feet(_ side: PartnerSide, _ index: Int) -> CGPoint {
        CGPoint(x: middle + side.sign * (Self.start + CGFloat(index) * Self.apart) * unit, y: ground)
    }

    /// How high the rope is.
    var rope: CGFloat { ground - Partner.hands * unit }

    func hands(_ side: PartnerSide, _ index: Int) -> CGPoint {
        CGPoint(x: feet(side, index).x + side.sign * (Partner.hands * Self.lean - 22) * unit, y: rope)
    }

    /// Where the rope leaves the last on a side and falls to the ground behind them.
    func tail(_ side: PartnerSide) -> [CGPoint] {
        let last = hands(side, max(0, (side == .me ? left : right) - 1))
        let falls: [(CGFloat, CGFloat)] = [(0, 0), (26, 13), (50, 44), (66, 76.5), (92, 79.5)]
        return falls.map { CGPoint(x: last.x + side.sign * $0.0 * unit, y: last.y + $0.1 * unit) }
    }
}
