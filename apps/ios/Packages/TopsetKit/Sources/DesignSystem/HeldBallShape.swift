import CoreGraphics

/// Where everything goes in the picture of whoever has the ball: them with the
/// plate behind, or them and the friend they throw it to, and everyone else out on the land.
struct HeldBallShape: Equatable {
    let room: PictureRoom
    /// Someone is about to catch it.
    let hasCatcher: Bool
    /// One of the picture's own points: 170 of them are as tall as a card.
    let unit: CGFloat
    /// Where they stand.
    let ground: CGFloat
    /// Where the land meets the sky.
    let horizon: CGFloat
    let faceSize: CGFloat
    /// The plate in the sky.
    let sun: CGRect

    /// Everyone else's places, across and how far from the horizon to the
    /// holder's feet: the sides first, then closer in.
    private static let places: [(across: CGFloat, near: CGFloat)] = [
        (0.87, 0.8), (0.12, 0.76), (0.75, 0.5), (0.26, 0.46), (0.94, 0.3), (0.05, 0.28), (0.66, 0.18), (0.35, 0.16),
        (0.5, 0.1),
    ]
    /// The same between two people whose feet reach the edges of a narrow picture.
    private static let between: [(across: CGFloat, near: CGFloat)] = [
        (0.42, 0.5), (0.59, 0.36), (0.5, 0.1),
    ]

    init(room: PictureRoom, hasCatcher: Bool) {
        self.room = room
        self.hasCatcher = hasCatcher
        let size = room.size
        let widest = size.width / 290
        guard !room.isCard else {
            unit = min(room.height / 170, widest)
            ground = room.down(0.935)
            horizon = room.down(0.82)
            // A short card has less sky over their heads for a pin.
            faceSize = min(26, room.height * 0.175)
            sun = CGRect(center: CGPoint(x: size.width / 2, y: room.down(0.56)), radius: room.height * 0.36)
            return
        }
        let fits = room.height / 330
        unit = min(hasCatcher ? 1.05 : 1.5, fits, hasCatcher ? widest : .infinity)
        ground = room.foot - room.height * 0.22
        horizon = ground - 95 * unit
        faceSize = 48 * min(1, fits)
        let radius = min(150, room.height * 0.28)
        sun = CGRect(center: CGPoint(x: size.width / 2, y: horizon - radius * 0.5), radius: radius)
    }

    /// Between someone's feet. The one with the ball is in the middle, or left of it to throw.
    func feet(_ side: PartnerSide) -> CGPoint {
        CGPoint(x: room.size.width / 2 + side.sign * (hasCatcher ? 86 : 14) * unit, y: ground)
    }

    /// The ball in the hands of someone standing on this side.
    func hands(_ side: PartnerSide) -> CGPoint {
        CGPoint(x: feet(side).x - side.sign * 37 * unit, y: ground - Partner.hands * unit)
    }

    /// The ball's middle, from 0 in the thrower's hands to 1 on its way to the friend.
    func ball(thrown: Double) -> CGPoint {
        let middle = room.size.width / 2
        let (start, there) = (hands(.me), CGFloat(thrown))
        let top = CGPoint(x: middle + 16 * unit, y: ground - 110 * unit)
        let bend = CGPoint(x: middle - 20 * unit, y: ground - 112 * unit)
        let back = 1 - there
        func along(_ part: KeyPath<CGPoint, CGFloat>) -> CGFloat {
            back * back * start[keyPath: part] + 2 * back * there * bend[keyPath: part]
                + there * there * top[keyPath: part]
        }
        return CGPoint(x: along(\.x), y: along(\.y))
    }

    /// Where someone without the ball stands, and the size of their face.
    func place(_ index: Int) -> (tip: CGPoint, face: CGFloat) {
        let places = hasCatcher && room.size.width < 330 * unit ? Self.between : Self.places
        let place = places[index % places.count]
        let face = (room.isCard ? 22 : 34) * (0.78 + 0.22 * place.near)
        // A whole pin stays inside, however narrow the picture.
        let edge = PinOutline.radius(face: face) + 4
        let across = min(max(place.across * room.size.width, edge), room.size.width - edge)
        return (CGPoint(x: across, y: horizon + (ground - horizon) * place.near), face)
    }
}
