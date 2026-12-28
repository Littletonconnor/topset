import CoreGraphics

/// Someone's block on a podium.
public struct PodiumBlock: Identifiable, Equatable, Sendable {
    public let id: String
    /// The cup on it; none while they have won nothing.
    let mark: TrophyCup.Mark?
    /// Under the face: a name, or how many they have won. Empty says nothing.
    let label: String
    /// 1 is the tallest block; two people level stand as high as each other.
    let place: Int

    public init(id: String, mark: TrophyCup.Mark?, label: String, place: Int) {
        self.id = id
        self.mark = mark
        self.label = label
        self.place = place
    }
}

/// How large a podium is drawn.
public nonisolated enum PodiumSize: Sendable {
    /// Across a page.
    case page
    /// On a card.
    case card

    var block: CGFloat { self == .page ? 104 : 88 }
    /// The widest a block gets with only two of them.
    var pair: CGFloat { self == .page ? 130 : 100 }
    var cup: CGFloat { self == .page ? 66 : 50 }
    var face: CGFloat { self == .page ? 44 : 34 }
    /// From one place's block to the next one up.
    var step: CGFloat { self == .page ? 24 : 14 }
    /// The lowest block, with room for a face and a number on its front.
    var base: CGFloat { self == .page ? 66 : 50 }
}

/// Where a podium's blocks and cups go.
struct PodiumShape: Equatable {
    let width: CGFloat
    let height: CGFloat
    let count: Int
    let size: PodiumSize

    private static let gap: CGFloat = 8
    /// The last place with a block of its own height.
    static let lowest = 3
    private static let margin: CGFloat = 16

    /// Room for the tallest block, the largest cup on it and the plate behind that, so words over it never touch the plate.
    static func height(_ size: PodiumSize) -> CGFloat {
        size.base + size.step * 3 + 3 + size.cup * scale(1) * TrophyCup.tall / 2 + plate(size)
    }

    /// The radius of the plate behind the winner's cup.
    static func plate(_ size: PodiumSize) -> CGFloat { size.cup * scale(1) * 0.9 }

    /// The winner's cup is the largest.
    static func scale(_ place: Int) -> CGFloat { place <= 1 ? 1.12 : place == 2 ? 0.92 : 0.8 }

    var block: CGFloat {
        let most = count <= 2 ? size.pair : size.block
        let columns = CGFloat(max(count, 1))
        return max(min(most, (width - Self.margin * 2 - Self.gap * (columns - 1)) / columns), 1)
    }

    /// A block's front.
    func front(_ index: Int, place: Int) -> CGRect {
        let columns = CGFloat(count)
        let left = (width - block * columns - Self.gap * (columns - 1)) / 2
        let tall = size.base + size.step * CGFloat(4 - min(max(place, 1), Self.lowest))
        return CGRect(
            x: left + CGFloat(index) * (block + Self.gap), y: height - tall, width: block, height: tall)
    }

    /// The cup on a block, its foot on the block's top.
    func cup(_ index: Int, place: Int) -> CGRect {
        let front = front(index, place: place)
        let wide = size.cup * Self.scale(place)
        return CGRect(
            x: front.midX - wide / 2, y: front.minY - 3 - wide * TrophyCup.tall, width: wide,
            height: wide * TrophyCup.tall)
    }
}
