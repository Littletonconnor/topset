import SwiftUI

/// Draws a straight of the track from the side, with its lanes numbered and a
/// chequered line to run through.
struct TrackPainter {
    let track: CGRect
    let light: TrailLight

    /// Where the lanes' lines are, down the track.
    private static let lines: [CGFloat] = [0, 0.17, 0.4, 0.68, 1]

    func paint(in context: GraphicsContext) {
        context.fill(Path(track.insetBy(dx: 0, dy: -2)), with: .color(.white))
        context.fill(Path(track), with: LandPainter.down(light.clay, from: track.minY, to: track.maxY))
        ClaySpecks(light: light).paint(over: track, in: context)
        for (index, share) in Self.lines.dropFirst().dropLast().enumerated() {
            let y = track.minY + track.height * share
            context.fill(
                Path(CGRect(x: 0, y: y, width: track.width, height: 1.4 + CGFloat(index) * 0.6)),
                with: .color(.white.opacity(0.9)))
        }
        for lane in 0..<Self.lines.count - 1 {
            let (top, foot) = (track.height * Self.lines[lane], track.height * Self.lines[lane + 1])
            var painted = context
            painted.translateBy(x: 24 - CGFloat(lane) * 3, y: track.minY + (top + foot) / 2)
            // Painted on the ground, so wider than they are tall.
            painted.scaleBy(x: 1.35, y: 1)
            GearLetters(words: "\(lane + 1)", size: (foot - top) * 0.62, width: 40, ink: .white.opacity(0.92))
                .paint(in: painted)
        }
        finish(in: context)
    }

    /// Two rows of squares that grow toward your feet.
    private func finish(in context: GraphicsContext) {
        let (rows, wide) = (8, track.height * 0.13)
        let start = track.minX + track.width * 0.87
        let down = { (row: Int) -> CGFloat in
            let share = CGFloat(row) / CGFloat(rows)
            return share * share * 0.45 + share * 0.55
        }
        for column in 0..<2 {
            for row in 0..<rows {
                let (from, to) = (down(row), down(row + 1))
                let left = { (share: CGFloat) in start - track.height * 0.35 * share + CGFloat(column) * wide }
                context.fill(
                    LandPainter.shape([
                        CGPoint(x: left(from), y: track.minY + track.height * from),
                        CGPoint(x: left(from) + wide, y: track.minY + track.height * from),
                        CGPoint(x: left(to) + wide, y: track.minY + track.height * to),
                        CGPoint(x: left(to), y: track.minY + track.height * to),
                    ]), with: .color((row + column).isMultiple(of: 2) ? .white : TrailLight.color(0x14242C)))
            }
        }
    }
}

/// The grain of a running track: light and dark crumbs, in the same places every time.
struct ClaySpecks {
    let light: TrailLight

    func paint(over area: CGRect, in context: GraphicsContext) {
        guard area.width > 0, area.height > 0 else { return }
        let each = min(700, Int(area.width * area.height / 42))
        for (pale, color) in [(true, Color.white.opacity(0.16)), (false, light.line.opacity(0.16))] {
            var crumbs = Path()
            for index in 0..<each {
                // Two steps that never fall into rows.
                let step = Double(index) + (pale ? 0.5 : 0.25)
                let across = (step * 0.754_877_666).truncatingRemainder(dividingBy: 1)
                let down = (step * 0.569_840_291).truncatingRemainder(dividingBy: 1)
                crumbs.addRect(
                    CGRect(
                        x: area.minX + across * area.width, y: area.minY + down * area.height, width: 1, height: 0.8))
            }
            context.fill(crumbs, with: .color(color))
        }
    }
}
