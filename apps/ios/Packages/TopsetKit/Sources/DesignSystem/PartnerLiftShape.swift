import CoreGraphics
import Foundation

/// Whose end of the bar it is.
public enum PartnerSide: CaseIterable, Sendable {
    /// The lifter, on the left.
    case me
    case friend

    /// Which way from the middle.
    var sign: CGFloat { self == .me ? -1 : 1 }
}

/// Where everything goes in the picture of two people pressing one bar. It
/// is drawn on a picture 150 points tall, and `unit` is one of those points.
struct PartnerLiftShape: Equatable {
    /// One person's joints. The arms and legs are the same on both sides of `x`.
    struct Lifter: Equatable {
        let x: CGFloat
        let face: CGPoint
        let shoulder: CGFloat
        let hip: CGFloat
        /// How far each knee is from the middle: further out the lower they stand.
        let knee: CGFloat
        /// Left and right, on the bar.
        let hands: [CGPoint]
    }

    let size: CGSize
    /// Nobody holds the friend's side yet, so it hangs lower.
    let isOpen: Bool
    /// From 0, with the knees bent, to 1, standing tall under the bar.
    let lift: Double

    /// Narrow pictures shrink the people, so both ends of the bar stay in.
    var unit: CGFloat { min(size.height / 150, size.width / 270) }
    var ground: CGFloat { size.height * 0.93 }
    var faceSize: CGFloat { 40 * unit }
    /// From the middle of the picture to each person.
    var apart: CGFloat { 46 * unit }
    /// From the middle of the bar to the first plate on each side.
    var plates: CGFloat { 110 * unit }
    /// How far the friend's end hangs.
    private var sag: CGFloat { 9 * unit * (isOpen ? 1 : dip) }
    private var dip: CGFloat { CGFloat(1 - lift) }

    /// The bar's height at a place across the picture.
    func bar(at x: CGFloat) -> CGFloat {
        ground - 114.5 * unit + dip * 13 * unit + sag * (x - across(.me)) / (2 * apart)
    }

    /// How far the bar is turned, in radians.
    var turn: CGFloat { atan2(sag, 2 * apart) }

    func across(_ side: PartnerSide) -> CGFloat { size.width / 2 + side.sign * apart }

    func lifter(_ side: PartnerSide) -> Lifter {
        let x = across(side)
        let half = faceSize / 2
        let face = CGPoint(x: x, y: bar(at: x) + 11 * unit + half)
        let shoulder = face.y + half * 0.72 + 2 * unit
        let bend = dip * 7 + (side == .friend && isOpen ? 4 : 0)
        return Lifter(
            x: x, face: face, shoulder: shoulder, hip: shoulder + (ground - shoulder) * 0.42,
            knee: (10 + bend * 0.5) * unit,
            hands: [-1, 1].map { hand in
                let reach = x + hand * (half + 3 * unit)
                return CGPoint(x: reach, y: bar(at: reach))
            })
    }
}
