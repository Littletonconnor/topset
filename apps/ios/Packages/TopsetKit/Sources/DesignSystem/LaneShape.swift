import CoreGraphics
import Foundation

/// A running track from your feet toward the horizon, a lane each. Minutes go
/// up the screen, and everything on it narrows as it gets further away.
struct LaneShape: Equatable {
    let lanes: Int
    let room: PictureRoom
    let horizon: CGFloat
    /// Where everyone starts.
    let foot: CGFloat
    let middle: CGFloat
    /// Half the track's width at the start.
    let half: CGFloat
    /// The minutes the horizon stands for.
    let span: Double
    let faceSize: CGFloat
    let sun: CGRect

    /// How far toward the horizon the track's whole span reaches.
    private static let depth: CGFloat = 0.8

    /// - Parameters:
    ///   - most: the most minutes anyone has done.
    init(most: Double, lanes: Int, room: PictureRoom) {
        self.lanes = max(lanes, 1)
        self.room = room
        span = max(30, most) * 1.16
        let size = room.size
        middle = size.width / 2
        if room.isCard {
            (horizon, foot, half) = (room.down(0.5), room.foot, min(room.height * 0.67, size.width * 0.4))
            sun = CGRect(
                center: CGPoint(x: size.width * 0.85, y: room.down(0.36)), radius: room.height * 0.24)
        } else {
            foot = room.foot - min(56, room.height * 0.12)
            horizon = min(max(size.height * 0.37, room.top + room.height * 0.3), foot - 90)
            half = min(size.width * 0.44, 260)
            let radius = min(92, max(20, horizon - room.top - 10) / 1.43)
            sun = CGRect(center: CGPoint(x: middle, y: horizon - radius * 0.43), radius: radius)
        }
        faceSize = min(room.isCard ? 28 : 52, half * 2 / CGFloat(self.lanes) + 4)
    }

    /// How large things are at some minutes.
    func scale(_ minutes: Double) -> CGFloat { 1 - Self.depth * CGFloat(minutes / span) }

    /// - Parameter lane: 0 at the left edge of the first lane, 1 at its right.
    func point(_ lane: CGFloat, _ minutes: Double) -> CGPoint {
        let near = scale(minutes)
        return CGPoint(
            x: middle + (lane / CGFloat(lanes) * 2 - 1) * half * near, y: horizon + (foot - horizon) * near)
    }

    /// The size of a face at some minutes: it shrinks less than the track does.
    func face(_ minutes: Double) -> CGFloat { (faceSize * (0.72 + 0.28 * scale(minutes))).rounded() }

    /// Where the track leaves the bottom of the picture, behind the start.
    var edge: Double { -span * Double((room.size.height - foot) / max(foot - horizon, 1) / Self.depth) - 4 }
    /// Where it fades into the distance.
    var end: Double { span * 1.15 }

    /// Where a line's label starts: beside the track, or beside the pin on the last lane where that covers it.
    func label(_ minutes: Double, clearOf last: Double) -> CGPoint {
        let end = point(CGFloat(lanes), minutes)
        let (tip, face) = (point(CGFloat(lanes) - 0.5, last), face(last))
        let covers = tip.y - face * 1.5...tip.y
        let beside = tip.x + PinOutline.radius(face: face) + 5
        return CGPoint(x: covers.contains(end.y) ? max(end.x + 9, beside) : end.x + 9, y: end.y)
    }

    /// The lines across it: every half hour, or further apart when there would be a crowd of them.
    var marks: [Double] {
        let every = [30.0, 60, 120, 300, 600].first { span / $0 <= 6 } ?? 1200
        return Array(stride(from: 0, to: span, by: every))
    }
}
