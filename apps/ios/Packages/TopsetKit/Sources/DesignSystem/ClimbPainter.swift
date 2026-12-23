import SwiftUI

/// Draws the sky, the far hills, the weeks' own land and the path over it.
struct ClimbPainter {
    let shape: ClimbShape
    let light: TrailLight
    /// How far along the path is walked, the first week being 0; nil before it starts.
    let reached: Double?
    /// A flag on the last week: the end of a block.
    var flagged = true

    private var width: CGFloat { shape.size.width }
    private var height: CGFloat { shape.size.height }

    func paint(in context: GraphicsContext) {
        context.fill(
            Path(CGRect(origin: .zero, size: shape.size)),
            with: .linearGradient(
                Gradient(colors: light.sky), startPoint: .zero, endPoint: CGPoint(x: 0, y: height * 0.8)))
        context.fill(
            Path(ellipseIn: CGRect(x: width - 62, y: 18, width: 38, height: 38)), with: .color(light.sun))
        let far = (0...40).map { step -> CGPoint in
            let turn = CGFloat(step) / 40
            return CGPoint(x: turn * width, y: height * (0.6 - 0.09 * sin(turn * 7.4 + 0.9) - 0.03 * sin(turn * 17)))
        }
        context.fill(land(under: far), with: .color(light.hills[0]))
        let ridge = shape.ridge(from: shape.ends.lowerBound, to: shape.ends.upperBound)
        context.fill(
            land(under: ridge),
            with: .linearGradient(
                Gradient(colors: [light.hills[1], light.climbFoot]),
                startPoint: CGPoint(x: 0, y: height * 0.42), endPoint: CGPoint(x: 0, y: height - 34)))
        path(in: context)
    }

    private func path(in context: GraphicsContext) {
        let last = Double(shape.weeks.count - 1)
        let start = reached ?? shape.ends.lowerBound
        if let reached {
            var walked = Path()
            walked.addLines(shape.ridge(from: shape.ends.lowerBound, to: min(reached, last)))
            context.stroke(walked, with: .color(.white), style: StrokeStyle(lineWidth: 4, lineCap: .round))
        }
        if start < last {
            var ahead = Path()
            ahead.addLines(shape.ridge(from: start, to: last))
            context.stroke(
                ahead, with: .color(.white.opacity(0.9)),
                style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [0.1, 6]))
        }
        for week in shape.weeks.indices {
            let point = shape.point(Double(week))
            let dot = Path(ellipseIn: CGRect(x: point.x - 4.5, y: point.y - 4.5, width: 9, height: 9))
            let behind = reached.map { Double(week) <= $0 } ?? false
            context.fill(dot, with: .color(behind ? .white : light.hills[2]))
            context.stroke(dot, with: .color(.white), lineWidth: 2)
        }
        if flagged { flag(at: shape.point(last), in: context) }
    }

    private func flag(at foot: CGPoint, in context: GraphicsContext) {
        var pole = Path()
        pole.move(to: CGPoint(x: foot.x, y: foot.y - 4))
        pole.addLine(to: CGPoint(x: foot.x, y: foot.y - 34))
        context.stroke(pole, with: .color(.white), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
        // Toward the block, so it is never cut off by the picture's edge.
        let cloth = Path { path in
            path.addLines([
                CGPoint(x: foot.x, y: foot.y - 35), CGPoint(x: foot.x - 17, y: foot.y - 29),
                CGPoint(x: foot.x, y: foot.y - 22),
            ])
            path.closeSubpath()
        }
        context.fill(cloth, with: .color(Palette.plateYellow))
    }

    private func land(under line: [CGPoint]) -> Path {
        Path { path in
            path.move(to: CGPoint(x: line.first?.x ?? 0, y: height))
            path.addLines(
                [CGPoint(x: line.first?.x ?? 0, y: height)] + line + [CGPoint(x: line.last?.x ?? 0, y: height)])
            path.closeSubpath()
        }
    }
}
