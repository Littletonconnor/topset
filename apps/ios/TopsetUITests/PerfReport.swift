import Foundation

/// What the debug app's `PerfProbe` wrote: milliseconds from process start
/// to each mark, and every frame that came late, stamped with the wall clock
/// so a test can pick the frames inside its own window.
struct PerfReport {
    struct LateFrame {
        /// Seconds since 1970, from the same clock the test reads.
        let at: TimeInterval
        /// How far past its target time the frame was shown.
        let hitchMilliseconds: Double
        /// How long the frame took from the one before.
        let durationMilliseconds: Double
    }

    let marks: [String: Double]
    let lateFrames: [LateFrame]
    /// One frame at the simulator's refresh rate.
    let frameMilliseconds: Double

    /// Reads the probe's file, nil until the app has written one.
    init?(file: URL) {
        guard let data = try? Data(contentsOf: file),
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return nil }
        marks = json["marks"] as? [String: Double] ?? [:]
        let rows = json["late_frames"] as? [[Double]] ?? []
        lateFrames = rows.compactMap { row in
            row.count == 3 ? LateFrame(at: row[0], hitchMilliseconds: row[1], durationMilliseconds: row[2]) : nil
        }
        frameMilliseconds = json["frame_ms"] as? Double ?? 1000 / 60
    }

    /// The late frames shown between two wall-clock times.
    func frames(from start: Date, to end: Date) -> [LateFrame] {
        lateFrames.filter { $0.at >= start.timeIntervalSince1970 && $0.at <= end.timeIntervalSince1970 }
    }
}

extension Array where Element == Double {
    /// The middle value of the five runs each path takes.
    var median: Double? {
        guard !isEmpty else { return nil }
        let sorted = sorted()
        return count.isMultiple(of: 2) ? (sorted[count / 2 - 1] + sorted[count / 2]) / 2 : sorted[count / 2]
    }
}
