import CoreGraphics

/// Where the lines of a race on one lift go: everyone starts at the bottom left, and up is stronger.
struct GainShape: Equatable {
    let size: CGSize
    let lines: [GainLine]
    let faceSize: CGFloat
    /// Whether percents and dates stand beside the lines.
    let labelled: Bool

    var left: CGFloat { 20 }
    var right: CGFloat { size.width - (labelled ? 52 : 20) }
    private var top: CGFloat { faceSize / 2 + 12 }
    private var bottom: CGFloat { size.height - (labelled ? 36 : 18) }

    /// The highest percent on the grid: an even number at least 4, past everyone's gain.
    var highest: Double {
        let most = lines.flatMap(\.points).map(\.gain).max() ?? 0
        return max(4, (most / 2).rounded(.up) * 2)
    }

    var ticks: [Double] { [0, highest / 2, highest] }

    /// A lift that slipped below its start stays on the line it began on.
    func point(_ point: GainLine.Point) -> CGPoint {
        let along = CGFloat(min(max(point.along, 0), 1))
        let up = CGFloat(min(max(point.gain, 0), highest) / highest)
        return CGPoint(x: left + (right - left) * along, y: bottom - (bottom - top) * up)
    }

    /// The middle of the face at a line's end. Two that would cover each
    /// other stand side by side, the later line's to the left.
    func end(of line: GainLine) -> CGPoint {
        guard let last = line.points.last else { return .zero }
        let tip = point(last)
        let hidden = lines.prefix { $0.id != line.id }.contains { other in
            guard let theirs = other.points.last.map(point) else { return false }
            return hypot(theirs.x - tip.x, theirs.y - tip.y) < faceSize * 0.7
        }
        let aside = hidden ? faceSize * 0.9 : 0
        // At the very start there is no room to the left.
        let shifted = tip.x - aside < faceSize / 2 ? tip.x + aside : tip.x - aside
        return CGPoint(x: min(max(shifted, faceSize / 2 + 3), size.width - faceSize / 2 - 3), y: tip.y)
    }
}
