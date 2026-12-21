import DesignSystem
import SwiftUI

/// The heart rate as a red trace across the screen, like a monitor beside a
/// treadmill: one beat's spike for each beat, spaced by the beat now, drawn
/// from the right and fading to the left. Flat and grey while nothing sends
/// a heart rate; still with Reduce Motion.
struct HeartMonitor: View {
    /// The beat now, nil with nothing to show.
    let bpm: Int?
    /// The reading is from the last 15 seconds. An older one (a watch saving
    /// every few minutes) beats dimmer with no pen, so it never looks live.
    var live = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private static let speed = 60.0
    private static let height = 72.0

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: bpm == nil || reduceMotion)) { context in
            Canvas { canvas, size in
                drawGrid(in: &canvas, size: size)
                let trace = Self.trace(size: size, bpm: bpm, now: context.date.timeIntervalSinceReferenceDate)
                let colour = bpm == nil ? Palette.ink3 : Palette.dataHRV.opacity(live ? 1 : 0.45)
                canvas.drawLayer { layer in
                    layer.addFilter(.shadow(color: colour.opacity(0.7), radius: 4))
                    layer.stroke(
                        trace, with: .color(colour),
                        style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                }
                if bpm != nil, live, let pen = trace.currentPoint {
                    canvas.fill(
                        Path(ellipseIn: CGRect(x: pen.x - 4, y: pen.y - 4, width: 8, height: 8)), with: .color(colour))
                }
            }
        }
        .frame(height: Self.height)
        .mask(LinearGradient(colors: [.clear, .black, .black], startPoint: .leading, endPoint: .trailing))
        .accessibilityHidden(true)
    }

    /// Faint lines every 16 points, like monitor paper.
    private func drawGrid(in canvas: inout GraphicsContext, size: CGSize) {
        var grid = Path()
        for row in stride(from: 0.0, through: size.height, by: 16) {
            grid.move(to: CGPoint(x: 0, y: row))
            grid.addLine(to: CGPoint(x: size.width, y: row))
        }
        canvas.stroke(grid, with: .color(Palette.dataHRV.opacity(0.08)), lineWidth: 0.5)
    }

    /// The trace from left to right, the right edge being now. Each beat is
    /// drawn through its own corners (the spike's tip included), so no frame
    /// can step over a spike, with flat line between beats.
    static func trace(size: CGSize, bpm: Int?, now: Double) -> Path {
        let middle = size.height * 0.62
        let first = now - size.width / speed
        func point(_ time: Double, _ height: Double) -> CGPoint {
            CGPoint(x: size.width - (now - time) * speed, y: middle - height * size.height * 0.5)
        }
        var path = Path()
        guard let bpm else {
            path.move(to: point(first, 0))
            path.addLine(to: point(now, 0))
            return path
        }
        let period = 60 / Double(max(bpm, 30))
        // A fast heart squeezes the beat to fit, as a real one shortens its pause.
        let squeeze = min(1, period / 0.7)
        path.move(to: point(first, height(at: first, period: period, squeeze: squeeze)))
        var beat = (first / period).rounded(.down)
        while beat * period <= now {
            for corner in beatShape {
                let time = beat * period + corner.time * squeeze
                if time > first, time < now { path.addLine(to: point(time, corner.height)) }
            }
            beat += 1
        }
        path.addLine(to: point(now, height(at: now, period: period, squeeze: squeeze)))
        return path
    }

    /// The trace's height at a moment, between the beat's corners.
    private static func height(at time: Double, period: Double, squeeze: Double) -> Double {
        let into = (time - (time / period).rounded(.down) * period) / squeeze
        guard let next = beatShape.firstIndex(where: { $0.time >= into }), next > 0 else { return 0 }
        let before = beatShape[next - 1]
        let after = beatShape[next]
        let share = (into - before.time) / max(after.time - before.time, 0.001)
        return before.height + (after.height - before.height) * share
    }

    /// One beat's corners in seconds from its start: a small rise, a dip, the
    /// tall spike, a deeper dip, then a slow hump, back to flat by 0.6 s.
    private static let beatShape: [(time: Double, height: Double)] = [
        (0, 0), (0.04, 0.06), (0.08, 0.12), (0.12, 0.06), (0.16, 0), (0.19, 0), (0.21, -0.12), (0.24, 1),
        (0.27, -0.3), (0.3, 0), (0.36, 0), (0.42, 0.12), (0.48, 0.22), (0.54, 0.12), (0.6, 0),
    ]
}
