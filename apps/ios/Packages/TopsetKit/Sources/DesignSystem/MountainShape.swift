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
        return 6 + size.width * 0.62 * pow(down, 0.86)
    }

    private var start: CGFloat { foot - min(24, (foot - top) * 0.16) }

    /// Where the path is at a share. It swings less the higher it gets, and ends at the summit.
    func point(_ share: Double) -> CGPoint { way(CGFloat(min(max(share, 0), 1))) }

    /// The path as it is drawn: a share below 0 is before its first step, where it drops out of the picture.
    private func way(_ along: CGFloat) -> CGPoint {
        let height = start - (start - top - 4) * (along < 0 ? along - 9 * along * along : along)
        let swing = half(height) * 0.62 * pow(max(0, 1 - along), 0.25)
        let turn = sin(along * 15.2 + 2.7) * (1 - pow(max(0, along), 6))
        return CGPoint(x: middle + swing * turn, y: height)
    }

    /// How large things are at a share: the top is further away.
    func scale(_ share: Double) -> CGFloat { 1 - 0.62 * CGFloat(min(max(share, 0), 1)) }

    /// The size of a face at a share: it shrinks less than the path, so a person at the top is still a person.
    func face(_ size: CGFloat, at share: Double) -> CGFloat { (size * (0.72 + 0.28 * scale(share))).rounded() }

    /// One side of the mountain from the summit down, -1 for the left and 1 for the right: a few points on a curve.
    func side(_ side: CGFloat) -> [CGPoint] {
        [0, 0.012, 0.05, 0.13, 0.26, 0.42, 0.6, 0.8, 1.03].map { (down: CGFloat) -> CGPoint in
            guard down > 0 else { return CGPoint(x: middle, y: top) }
            let height = top + (foot - top) * down
            let uneven = size.width * 0.01 * sin(down * 8 + side * 1.4)
            // The very top is rounded, not a needle.
            let rounded = down < 0.02 ? top + (foot - top) * 0.006 : height
            return CGPoint(x: middle + side * (half(height) - 6 + uneven), y: rounded)
        }
    }

    /// The path between two shares, `half` points either side of its middle at the foot, with a round end.
    func ribbon(from start: Double, to end: Double, half: CGFloat) -> Path {
        guard end > start else { return Path() }
        var left: [CGPoint] = []
        var right: [CGPoint] = []
        for step in 0...220 {
            let share = start + (end - start) * Double(step) / 220
            let here = way(CGFloat(share))
            let wide = half * scale(share)
            let run = heading(at: share)
            left.append(CGPoint(x: here.x - run.y * wide, y: here.y + run.x * wide))
            right.append(CGPoint(x: here.x + run.y * wide, y: here.y - run.x * wide))
        }
        let (tip, run, wide) = (way(CGFloat(end)), heading(at: end), half * scale(end))
        let cap = (1..<8).map { step -> CGPoint in
            let turn = CGFloat(step) / 8 * .pi
            return CGPoint(
                x: tip.x + wide * (run.x * sin(turn) - run.y * cos(turn)),
                y: tip.y + wide * (run.y * sin(turn) + run.x * cos(turn)))
        }
        return LandPainter.shape(left + cap + right.reversed())
    }

    /// Which way the path runs at a share, one point long.
    private func heading(at share: Double) -> CGPoint {
        let along = CGFloat(min(share, 0.998))
        let (before, after) = (way(along - 0.002), way(along + 0.002))
        let run = CGPoint(x: after.x - before.x, y: after.y - before.y)
        let length = max(hypot(run.x, run.y), 0.001)
        return CGPoint(x: run.x / length, y: run.y / length)
    }

    /// The way still to climb, as places a dot goes: closer together the further up, and none on the snow.
    func dots(from share: Double, apart: CGFloat) -> [(point: CGPoint, scale: CGFloat)] {
        var dots: [(point: CGPoint, scale: CGFloat)] = []
        var last = point(share)
        var walked: CGFloat = 0
        for along in stride(from: share, to: 0.97, by: 0.002) {
            let here = point(along)
            guard here.y > top + (foot - top) * 0.21 else { break }
            walked += hypot(here.x - last.x, here.y - last.y)
            last = here
            guard walked > apart * scale(along) + 3 else { continue }
            dots.append((here, scale(along)))
            walked = 0
        }
        return dots
    }
}
