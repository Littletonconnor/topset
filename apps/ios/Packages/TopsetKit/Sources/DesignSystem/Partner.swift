import SwiftUI

/// One of the two lifters who train together, lit for the hour and facing the
/// other, with their arms out. They stand on `ground`, wherever they lean.
struct Partner: View {
    let side: PartnerSide
    let light: TrailLight
    /// One point of a picture 170 points tall.
    let unit: CGFloat
    /// Between their feet.
    let ground: CGPoint
    /// How far back they lean: across for each point up.
    var lean: CGFloat = 0

    /// From their head to the ground, in units, and how far behind their feet their head is.
    static let head = CGSize(width: 20, height: 103)
    /// How high their hands are, in units.
    static let hands: CGFloat = 78.5
    private static let feet: CGFloat = 120

    var body: some View {
        let size = CGSize(width: BallPassShape.figure.width * unit, height: BallPassShape.figure.height * unit)
        let slant = -side.sign * lean
        light.pass(side == .me ? "me" : "friend")
            .resizable()
            .frame(width: size.width, height: size.height)
            .transformEffect(CGAffineTransform(a: 1, b: 0, c: slant, d: 1, tx: -slant * Self.feet * unit, ty: 0))
            .position(x: ground.x, y: ground.y + size.height / 2 - Self.feet * unit)
    }

    /// Where a pin over their head points.
    static func head(_ side: PartnerSide, ground: CGPoint, unit: CGFloat, lean: CGFloat = 0) -> CGPoint {
        CGPoint(
            x: ground.x + side.sign * (head.width + head.height * lean) * unit, y: ground.y - (head.height + 1) * unit)
    }
}

extension TrailLight {
    /// One part of the picture of two people training together, in this light.
    func pass(_ part: String) -> Image {
        let time =
            switch self {
            case .day: "day"
            case .dusk: "dusk"
            case .night: "night"
            }
        return Image("pass-\(part)-\(time)", bundle: .module).interpolation(.high)
    }
}
