import CoreGraphics
import Foundation

/// The trail seen from the side: a walked path over hills that runs off the
/// far edge, with nothing at the end of it.
struct TrailShape: Equatable {
    let room: PictureRoom
    /// The most anyone has walked and run, in metres.
    var furthest: Double
    var faceSize: CGFloat = 0
    /// The flag; nil for a trail that goes on.
    var finish: Double?
    /// What it is laid out for while people are still on their way there; nil for where they are.
    var most: Double?

    /// Room at the start for a whole face.
    private var start: CGFloat { max(26, faceSize / 2 + PinOutline.ring + TrailCrowd.margin) }
    /// The plate in the sky, below the words when there are some.
    var sun: CGRect {
        CGRect(center: CGPoint(x: size.width * 0.78, y: room.down(0.5)), radius: room.height * 0.4)
    }

    var size: CGSize { room.size }

    /// Everyone fits with path left ahead of them, and a short week doesn't
    /// put the first mile at the far edge. Whoever goes past a flag leaves it behind them.
    var span: Double {
        let far = max(most ?? furthest, furthest)
        return finish.map { max($0, far, 1) } ?? max(far * 1.22, 5000)
    }

    /// How far along the picture a distance is.
    func across(_ metres: Double) -> CGFloat { start + CGFloat(metres / span) * (size.width - 38 - start) }

    /// The path's height at a point across.
    func path(at across: CGFloat) -> CGFloat {
        let turn: CGFloat = across / max(size.width, 1)
        let hill: CGFloat = 0.17 * sin(turn * 4.6 - 0.9)
        let bump: CGFloat = 0.035 * sin(turn * 9 + 1.6)
        return room.down(0.80 - hill - bump)
    }
}
