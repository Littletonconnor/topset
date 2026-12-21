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

    /// The trace from left to right, the right edge being now: one point
    /// every 1.5 pt, each read from the beat's shape worked out once.
    static func trace(size: CGSize, bpm: Int?, now: Double) -> Path {
        let middle = size.height * 0.62
        let period = 60 / Double(max(bpm ?? 60, 30))
        let samples = Double(shape.count)
        var path = Path()
        for x in stride(from: 0.0, through: size.width, by: 1.5) {
            let time = now - (size.width - x) / speed
            var phase = (time / period).truncatingRemainder(dividingBy: 1)
            if phase < 0 { phase += 1 }
            let height = bpm == nil ? 0 : shape[min(shape.count - 1, Int(phase * samples))]
            let point = CGPoint(x: x, y: middle - height * size.height * 0.5)
            if x == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        return path
    }

    /// One beat's shape over its phase in 400 steps: a small rise, the tall
    /// spike with a dip either side, then a slow hump.
    private static let shape: [Double] = (0..<400).map { step in
        let phase = Double(step) / 400
        return 0.12 * bump(phase, at: 0.14, width: 0.025) - 0.12 * bump(phase, at: 0.235, width: 0.01)
            + bump(phase, at: 0.27, width: 0.012) - 0.3 * bump(phase, at: 0.3, width: 0.012)
            + 0.22 * bump(phase, at: 0.52, width: 0.045)
    }

    private static func bump(_ phase: Double, at centre: Double, width: Double) -> Double {
        let distance = (phase - centre) / width
        return exp(-distance * distance / 2)
    }
}
