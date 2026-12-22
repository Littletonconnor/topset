import DesignSystem
import SwiftUI

/// The heart rate as a red trace across the screen, like a monitor beside a
/// treadmill: one beat's spike for each beat, drawn from the right and fading
/// to the left. Each beat keeps the moment it started, and only the next one
/// is spaced by the beat now, so a new reading (a strap sends one a second)
/// never shifts the beats already on screen. Flat and grey while nothing
/// sends a heart rate; still with Reduce Motion.
struct HeartMonitor: View {
    /// The beat now, nil with nothing to show.
    let bpm: Int?
    /// The reading is from the last 15 seconds. An older one (a watch saving
    /// every few minutes) beats dimmer with no pen, so it never looks live.
    var live = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var train = BeatTrain()
    private static let speed = 60.0
    private static let height = 72.0

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: bpm == nil || reduceMotion)) { context in
            Canvas { canvas, size in
                drawGrid(in: &canvas, size: size)
                let trace = liveTrace(size: size, now: context.date.timeIntervalSinceReferenceDate)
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

    /// The trace now, its beats kept where they started.
    private func liveTrace(size: CGSize, now: Double) -> Path {
        guard let bpm else { return Self.trace(size: size, bpm: nil, now: now) }
        let beats = train.beats(until: now, bpm: bpm, window: size.width / Self.speed)
        return Self.trace(size: size, beats: beats, period: BeatTrain.period(bpm), now: now)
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

    /// The trace at a steady rate, every beat on the same grid: what a
    /// reading that never changes draws, and flat without one.
    static func trace(size: CGSize, bpm: Int?, now: Double) -> Path {
        guard let bpm else {
            let middle = size.height * 0.62
            var path = Path()
            path.move(to: CGPoint(x: 0, y: middle))
            path.addLine(to: CGPoint(x: size.width, y: middle))
            return path
        }
        let period = BeatTrain.period(bpm)
        let first = ((now - size.width / speed) / period).rounded(.down)
        let beats = Array(stride(from: first * period, through: now, by: period))
        return trace(size: size, beats: beats, period: period, now: now)
    }

    /// The trace from left to right, the right edge being now, with a beat
    /// starting at each of `beats` (oldest first). Each beat is drawn through
    /// its own corners (the spike's tip included), so no frame can step over a
    /// spike, with flat line between beats.
    static func trace(size: CGSize, beats: [Double], period: Double, now: Double) -> Path {
        let middle = size.height * 0.62
        let first = now - size.width / speed
        func point(_ time: Double, _ height: Double) -> CGPoint {
            CGPoint(x: size.width - (now - time) * speed, y: middle - height * size.height * 0.5)
        }
        // A fast heart squeezes the beat to fit, as a real one shortens its pause.
        let squeeze = min(1, period / 0.7)
        var path = Path()
        path.move(to: point(first, height(at: first, beats: beats, squeeze: squeeze)))
        for start in beats where start + beatLength * squeeze > first && start < now {
            for corner in beatShape {
                let time = start + corner.time * squeeze
                if time > first, time < now { path.addLine(to: point(time, corner.height)) }
            }
        }
        path.addLine(to: point(now, height(at: now, beats: beats, squeeze: squeeze)))
        return path
    }

    /// The trace's height at a moment, between the corners of the beat it falls in.
    private static func height(at time: Double, beats: [Double], squeeze: Double) -> Double {
        guard let start = beats.last(where: { $0 <= time }) else { return 0 }
        let into = (time - start) / squeeze
        guard let next = beatShape.firstIndex(where: { $0.time >= into }), next > 0 else { return 0 }
        let before = beatShape[next - 1]
        let after = beatShape[next]
        let share = (into - before.time) / max(after.time - before.time, 0.001)
        return before.height + (after.height - before.height) * share
    }

    /// Seconds one beat's shape lasts before the line runs flat.
    private static let beatLength = 0.6

    /// One beat's corners in seconds from its start: a small rise, a dip, the
    /// tall spike, a deeper dip, then a slow hump, back to flat by 0.6 s.
    private static let beatShape: [(time: Double, height: Double)] = [
        (0, 0), (0.04, 0.06), (0.08, 0.12), (0.12, 0.06), (0.16, 0), (0.19, 0), (0.21, -0.12), (0.24, 1),
        (0.27, -0.3), (0.3, 0), (0.36, 0), (0.42, 0.12), (0.48, 0.22), (0.54, 0.12), (0.6, 0),
    ]
}

/// When each beat on the trace started. A beat keeps its start once it has
/// one; the next is due one period of the beat now after the last, so a new
/// reading changes only the spacing from here on. Starts older than the
/// trace's width are let go.
final class BeatTrain {
    private var starts: [Double] = []

    static func period(_ bpm: Int) -> Double { 60 / Double(max(bpm, 30)) }

    func beats(until now: Double, bpm: Int, window: Double) -> [Double] {
        let period = Self.period(bpm)
        // Starting, or back after a gap longer than the trace: a steady run of beats ending now.
        if let last = starts.last, now - last <= window, last <= now {
            while let last = starts.last, last + period <= now { starts.append(last + period) }
        } else {
            starts = Array(stride(from: now - (window / period).rounded(.up) * period, through: now, by: period))
        }
        if let keep = starts.firstIndex(where: { $0 >= now - window - 1 }), keep > 0 { starts.removeFirst(keep) }
        return starts
    }
}
