import Activities
import Foundation

/// A made-up run for the Live Activity's previews.
nonisolated enum RunActivitySamples {
    static let run = RunActivityAttributes(
        startedAt: .now.addingTimeInterval(-1450), walking: false, treadmill: false)

    static let running = RunActivityAttributes.ContentState(
        clockStart: .now.addingTimeInterval(-1450), pausedAt: nil, distance: "2.72", unit: "mi", pace: "8:52",
        bpm: 148)

    static let paused = RunActivityAttributes.ContentState(
        clockStart: .now.addingTimeInterval(-1450), pausedAt: "24:10", distance: "2.72", unit: "mi", pace: "8:52",
        bpm: nil)
}
