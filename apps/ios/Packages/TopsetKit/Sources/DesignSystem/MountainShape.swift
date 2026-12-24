import SwiftUI

/// One mountain with a path winding from its foot to its summit, the same in
/// a card and over a whole screen. A share is how far up the path someone is:
/// 0 at the foot, 1 at the top.
struct MountainShape: Equatable {
    let size: CGSize
    /// The summit, down the picture.
    let top: CGFloat
    /// Where the mountain stands: the bottom of the picture, or where a panel starts to cover it.
    let foot: CGFloat

    /// The summit, across the picture.
    var middle: CGFloat { size.width * 0.52 }

    /// Half the mountain's width at a height.
    func half(_ height: CGFloat) -> CGFloat {
        let down = max(0, (height - top) / max(foot - top, 1))
        return 10 + size.width * 0.62 * pow(down, 0.82)
    }

    private var start: CGFloat { foot - min(24, (foot - top) * 0.16) }

    /// Where the path is at a share. It swings less the higher it gets, and ends at the summit.
    func point(_ share: Double) -> CGPoint {
        let along = CGFloat(min(max(share, 0), 1))
        let height = start - (start - top - 4) * along
        let swing = half(height) * 0.62 * pow(1 - along, 0.25)
        let turn = sin(along * 15.2 + 2.7) * (1 - pow(along, 6))
        return CGPoint(x: middle + swing * turn, y: height)
    }

    /// How large things are at a share: the top is further away.
    func scale(_ share: Double) -> CGFloat { 1 - 0.62 * CGFloat(min(max(share, 0), 1)) }

    /// The size of a face at a share: it shrinks less than the path, so a person at the top is still a person.
    func face(_ size: CGFloat, at share: Double) -> CGFloat { (size * (0.72 + 0.28 * scale(share))).rounded() }

    /// One side of the mountain from the summit down, -1 for the left and 1 for the right.
    func side(_ side: CGFloat) -> [CGPoint] {
        (0...40).map { step in
            let turn = CGFloat(step)
            let height = top + (foot - top) * turn / 40
            guard step > 0 else { return CGPoint(x: middle, y: top) }
            let rough: CGFloat = 7 * sin(turn * 1.7 + side) + 5 * sin(turn * 0.63 + 2 * side)
            let unit = min(1, (foot - top) / 300)
            return CGPoint(x: middle + side * (half(height) + rough * unit * min(1, turn / 8)), y: height)
        }
    }

    /// The path between two shares, `half` points either side of its middle at the foot.
    func ribbon(from start: Double, to end: Double, half: CGFloat) -> Path {
        guard end > start else { return Path() }
        var left: [CGPoint] = []
        var right: [CGPoint] = []
        for step in 0...220 {
            let share = start + (end - start) * Double(step) / 220
            let here = point(share)
            let (before, after) = (point(share - 0.002), point(share + 0.002))
            let run = CGPoint(x: after.x - before.x, y: after.y - before.y)
            let length = max(hypot(run.x, run.y), 0.001)
            let wide = half * scale(share)
            let aside = CGPoint(x: -run.y / length * wide, y: run.x / length * wide)
            left.append(CGPoint(x: here.x + aside.x, y: here.y + aside.y))
            right.append(CGPoint(x: here.x - aside.x, y: here.y - aside.y))
        }
        return LandPainter.shape(left + right.reversed())
    }
}
