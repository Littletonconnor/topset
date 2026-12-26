import CoreGraphics

/// Where a picture is, which decides what it keeps clear of.
public enum PicturePlace: Hashable, Sendable {
    /// Across the top of a card.
    case card
    /// The last `height` points of a card it fills, below the card's words in its sky.
    case underWords(height: CGFloat)
    /// The whole screen, with a title over the first `words` points and a panel over the last `covered`.
    case screen(covered: CGFloat, words: CGFloat = 0)
}

/// The part of a picture nothing covers.
struct PictureRoom: Equatable {
    let size: CGSize
    let isCard: Bool
    /// Where the words end.
    let top: CGFloat
    /// Where the panel starts, or the bottom of a card.
    let foot: CGFloat

    /// However tall the words and the panel are, a picture keeps this much.
    private static let least: CGFloat = 190

    init(_ size: CGSize, place: PicturePlace) {
        self.size = size
        switch place {
        case .card: (isCard, top, foot) = (true, 0, size.height)
        case .underWords(let height): (isCard, top, foot) = (true, max(0, size.height - height), size.height)
        case .screen(let covered, let words):
            let foot = max(size.height - covered, size.height * 0.5)
            (isCard, self.foot, top) = (false, foot, max(0, min(words, foot - Self.least)))
        }
    }

    var height: CGFloat { foot - top }

    /// A part of the way down it: 0 under the words, 1 at the foot.
    func down(_ share: CGFloat) -> CGFloat { top + height * share }
}

extension CGRect {
    /// Round a middle.
    init(center: CGPoint, radius: CGFloat) {
        self.init(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
    }
}
