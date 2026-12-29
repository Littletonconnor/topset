import CoreGraphics
import Foundation

/// Which of the two people it is.
public enum PartnerSide: CaseIterable, Sendable {
    /// The lifter, on the left.
    case me
    case friend

    /// Which way from the middle.
    var sign: CGFloat { self == .me ? -1 : 1 }
}

/// Where everything goes in the picture of two people passing a ball. It is
/// drawn on a picture 170 points tall, and `unit` is one of those points.
struct BallPassShape: Equatable {
    let size: CGSize
    /// They stand higher, on ground deep enough for a button, and leave the sky to a card's words.
    var isOverButton = false

    /// A lifter's picture, in units.
    static let figure = CGSize(width: 122, height: 130)
    /// The ball's picture is a little larger than the ball.
    static let ball: CGFloat = 28

    /// Narrow pictures shrink the people, so both stay in. A card taller than the picture leaves the room to its
    /// words, however wide it is.
    var unit: CGFloat { min(isOverButton ? 0.84 : min(size.height / 170, 1), size.width / 290) }
    /// Where their feet are.
    var ground: CGFloat { isOverButton ? size.height - Self.buttonFoot + 10 : size.height * 0.935 }
    /// How deep the ground is under a button.
    static let buttonFoot: CGFloat = 66
    /// The plate in the sky, between the two of them. It is as large as they are, so a tall picture keeps
    /// its sky for words.
    var plate: CGRect {
        let radius = 68 * unit
        return CGRect(
            x: size.width / 2 - radius, y: ground - 70.55 * unit - radius, width: radius * 2, height: radius * 2)
    }
    var faceSize: CGFloat { 34 * unit }
    var openFaceSize: CGFloat { 46 * unit }

    func across(_ side: PartnerSide) -> CGFloat { size.width / 2 + side.sign * 86 * unit }

    /// Where a person's pin points: just above their head, which is behind their feet's middle.
    func head(_ side: PartnerSide) -> CGPoint {
        CGPoint(x: across(side) + side.sign * 20 * unit, y: ground - 103 * unit)
    }

    /// Where the open pin touches the ground.
    var spot: CGPoint { CGPoint(x: across(.friend), y: ground - 2 * unit) }

    /// From the lifter's hands, where the ball waits, to over the middle.
    private var hands: CGPoint { CGPoint(x: across(.me) + 37 * unit, y: ground - 78.5 * unit) }
    private var top: CGPoint { CGPoint(x: size.width / 2 + 5 * unit, y: ground - 109 * unit) }
    private var bend: CGPoint { CGPoint(x: size.width / 2 - 24 * unit, y: ground - 107 * unit) }

    /// The ball's middle, from 0 in the lifter's hands to 1 on its way to the friend.
    func ball(thrown: Double) -> CGPoint {
        let there = CGFloat(thrown)
        let back = 1 - there
        func along(_ part: KeyPath<CGPoint, CGFloat>) -> CGFloat {
            back * back * hands[keyPath: part] + 2 * back * there * bend[keyPath: part]
                + there * there * top[keyPath: part]
        }
        return CGPoint(x: along(\.x), y: along(\.y))
    }
}
