import SwiftUI

/// Where the cards go.
struct CardDeckShape: Equatable {
    /// How much taller than wide a card is.
    static let tall: CGFloat = 1.4
    /// The most edges a pack shows.
    static let mostEdges = 9

    let width: CGFloat
    /// The middle of the top card, or of the fan.
    let middle: CGPoint
    let horizon: CGFloat
    /// The plate in the sky.
    let sun: CGRect
    private let count: Int

    init(room: PictureRoom, count: Int) {
        self.count = count
        let size = room.size
        // A fan is a little over three cards wide.
        width =
            count > 1
            ? min(room.height * 0.86 / 1.62, size.width / 3.5, 130)
            : min(room.height * 0.86 / Self.tall, size.width * 0.58, 232)
        middle = CGPoint(x: size.width / 2, y: room.down(0.5))
        horizon = room.down(room.isCard ? 0.78 : 0.76)
        let radius = min(190, room.height * 0.42)
        sun = CGRect(center: CGPoint(x: middle.x, y: room.down(0.42)), radius: radius)
    }

    /// How many edges show with this many cards to come: all of a thick pack's, then one for each card.
    func pack(_ left: Int) -> Int { min(max(left, 0), Self.mostEdges) }

    /// From the middle of the fan, in cards.
    private func out(_ index: Int) -> CGFloat { CGFloat(index) - CGFloat(count - 1) / 2 }

    func turn(_ index: Int) -> Double { Double(out(index)) * 10 }

    func place(_ index: Int) -> CGPoint {
        let out = out(index)
        return CGPoint(x: middle.x + out * width * 0.64, y: middle.y + out * out * width * 0.055)
    }
}
