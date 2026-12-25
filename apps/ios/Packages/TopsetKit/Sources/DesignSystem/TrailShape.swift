import CoreGraphics
import Foundation

/// The trail seen from the side: a walked path over hills that runs off the
/// far edge, with nothing at the end of it.
struct TrailShape: Equatable {
    let size: CGSize
    /// The most anyone has walked and run, in metres.
    let furthest: Double
    var faceSize: CGFloat = 0
    /// Two lines of words are over the picture's top, so everything stays lower.
    var underWords = false
    /// The flag at the end of a relay; nil for a trail that goes on.
    var finish: Double?

    /// Room at the start for a whole face.
    private var start: CGFloat { max(26, faceSize / 2 + PinOutline.ring + TrailCrowd.margin) }
    /// The plate in the sky, below the words when there are some.
    var sun: CGRect {
        let radius = size.height * (underWords ? 0.27 : 0.4)
        return CGRect(
            x: size.width * 0.78 - radius, y: size.height * (underWords ? 0.6 : 0.5) - radius, width: radius * 2,
            height: radius * 2)
    }

    /// Everyone fits with path left ahead of them, and a short week doesn't
    /// put the first mile at the far edge.
    var span: Double { finish.map { max($0, 1) } ?? max(furthest * 1.22, 5000) }

    /// How far along the picture a distance is.
    func across(_ metres: Double) -> CGFloat { start + CGFloat(metres / span) * (size.width - 38 - start) }

    /// The path's height at a point across.
    func path(at across: CGFloat) -> CGFloat {
        let turn: CGFloat = across / max(size.width, 1)
        let hill: CGFloat = 0.17 * sin(turn * 4.6 - 0.9)
        let bump: CGFloat = 0.035 * sin(turn * 9 + 1.6)
        return size.height * (underWords ? 0.86 - (hill + bump) / 2 : 0.80 - hill - bump)
    }
}
