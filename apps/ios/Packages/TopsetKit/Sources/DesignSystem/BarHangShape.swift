import SwiftUI

/// Where the bar, its posts and everyone on it go.
struct BarHangShape: Equatable {
    /// The most people the bar has room for.
    static let most = 4
    static let drawing = "dead-hang"
    /// How far down the drawing its own bar and its feet are.
    private static let ownBar: CGFloat = 0.12
    private static let feet: CGFloat = 0.94

    let size: CGSize
    let ground: CGFloat
    /// The bar's middle, down the picture.
    let bar: CGFloat
    /// Half its length.
    let half: CGFloat
    /// One of the picture's own points: 1 on a phone's full screen.
    let unit: CGFloat
    let faceSize: CGFloat
    /// The side of one hanger's drawing.
    let figure: CGFloat
    let horizon: CGFloat
    /// The plate in the sky.
    let sun: CGRect
    private let count: Int

    init(room: PictureRoom, count: Int) {
        self.count = max(count, 1)
        size = room.size
        ground = room.foot - room.height * (room.isCard ? 0.06 : 0.12)
        unit = room.isCard ? min(1, room.height / 260) : min(1.1, room.height / 440)
        faceSize = room.isCard ? min(26, room.height * 0.18) : min(46, room.height * 0.1)
        bar = room.top + PinOutline.height(face: faceSize) + 9 * unit + (room.isCard ? 2 : 10)
        // From the bar to the feet, with air under them.
        let hung = (ground - bar) * 0.9 / (Self.feet - Self.ownBar)
        let people = CGFloat(self.count)
        half = min(size.width * 0.42, max(room.height * (room.isCard ? 0.42 : 0.26), people * hung * 0.17))
        figure = min(310, hung, half * 2 / (people * 0.32), size.width * 0.8)
        horizon = ground - (ground - bar) * 0.24
        let radius = min(165, (ground - bar) * 0.42)
        sun = CGRect(center: CGPoint(x: size.width / 2, y: bar + (ground - bar) * 0.42), radius: radius)
    }

    func across(_ index: Int) -> CGFloat {
        let people = CGFloat(count)
        return size.width / 2 + ((CGFloat(index) + 0.5) / people - 0.5) * half * 1.76
    }

    /// How far the bar gives under everyone, at its middle and less toward its posts.
    func dip(at x: CGFloat) -> CGFloat {
        let out = min(1, abs(x - size.width / 2) / max(half, 1))
        return 9 * unit * (1 - out * out)
    }

    /// Their drawing, placed so its hands are on the bar.
    func lifter(_ index: Int) -> LiftSceneLayout {
        let feet = bar + figure * (Self.feet - Self.ownBar)
        // No floor of its own and no shadow at their feet, which are off the ground.
        return LiftSceneLayout(
            size: size, across: across(index) / max(size.width, 1), share: 1, clear: size.height - feet,
            tallest: figure, place: .gym, leading: .openSky)
    }

    /// One hanger without the bar in their drawing: their arms, their body and their feet.
    func outline(_ index: Int) -> Path {
        let side = lifter(index).figure
        let corners: [(CGFloat, CGFloat)] = [(-0.13, -0.005), (0.13, -0.005), (0.13, 0.9), (-0.13, 0.9)]
        return LandPainter.shape(corners.map { CGPoint(x: across(index) + $0 * side, y: bar + $1 * side) })
    }
}
