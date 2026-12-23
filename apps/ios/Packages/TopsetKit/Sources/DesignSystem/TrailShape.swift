import CoreGraphics
import Foundation

/// The trail seen from the side: a walked path over hills that runs off the
/// far edge, with nothing at the end of it.
struct TrailShape: Equatable {
    let size: CGSize
    /// The most anyone has walked and run, in metres.
    let furthest: Double

    /// Everyone fits with path left ahead of them, and a short week doesn't
    /// put the first mile at the far edge.
    var span: Double { max(furthest * 1.22, 5000) }

    /// How far along the picture a distance is.
    func across(_ metres: Double) -> CGFloat { 26 + CGFloat(metres / span) * (size.width - 64) }

    /// The path's height at a point across.
    func path(at across: CGFloat) -> CGFloat {
        let turn: CGFloat = across / max(size.width, 1)
        let hill: CGFloat = 0.17 * sin(turn * 4.6 - 0.9)
        let bump: CGFloat = 0.05 * sin(turn * 13 + 1)
        return size.height * (0.80 - hill - bump)
    }

    /// A ridge behind the path: 0 is the far one.
    func ridge(_ index: Int, at across: CGFloat) -> CGFloat {
        let base: CGFloat = [0.44, 0.30][index]
        let swell: CGFloat = [0.10, 0.08][index]
        let waves: CGFloat = [8.17, 13.2][index]
        let turn: CGFloat = across / max(size.width, 1)
        let place = CGFloat(index)
        let hill: CGFloat = swell * sin(turn * waves + place * 2 + 0.6)
        let bump: CGFloat = 0.035 * sin(turn * 21 + place)
        return size.height * (1 - base - hill - bump)
    }
}
