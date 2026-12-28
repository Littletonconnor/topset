import Activities
import ActivityKit
import Foundation
import Store
import Training

/// The run, class or other cardio being tracked, on the Lock Screen and in the Dynamic
/// Island. Started with the run, brought up to date as readings arrive, ended
/// when the run is saved or discarded.
public enum RunActivity {
    private static let shown = LiveActivityLine<RunActivityAttributes>(area: "live-activity.start-run")
    private static var gate = RunActivityGate()

    /// What it shows at `now`: the live screen's own figures.
    static func state(
        of track: RunTrack, activity: CardioActivity, at now: Date, unit: RunUnit = RunUnit(.current)
    ) -> RunActivityAttributes.ContentState {
        // Zones aren't shown, so any will do.
        let reading = LiveRunReading(track: track, at: now, unit: unit, zones: HeartZones(maxBpm: 190))
        return .init(
            clockStart: track.clockStart,
            pausedAt: track.isPaused ? timeText(reading.seconds) : nil,
            distance: activity.measure == .time ? nil : reading.distanceText,
            unit: reading.unitText,
            pace: activity.isOnFoot ? (reading.recentPace ?? reading.avgPace).map(timeText) : nil,
            // A watch's reading from minutes ago would pass for one now.
            bpm: reading.heart.flatMap { $0.age <= 60 ? $0.bpm : nil }
        )
    }

    /// Starts it for this run, or brings it up to date, at most every few
    /// seconds. iOS starts one only while the app is on screen, so a run
    /// reopened in the background picks up the one still there, or gets one
    /// when the lifter opens the app.
    public static func sync(_ track: RunTrack, activity: CardioActivity, now: Date = .now) {
        let current = state(of: track, activity: activity, at: now)
        guard gate.lets(current, at: now) else { return }
        let content = ActivityContent(state: current, staleDate: current.staleDate(at: now))
        let startedAt = track.startedAt
        let attributes = RunActivityAttributes(
            startedAt: startedAt, walking: activity.isWalk, treadmill: activity.isTreadmill,
            exerciseID: activity.exerciseID, name: activity.title)
        shown.show(attributes, content) { follows($0, startedAt) }
    }

    /// Takes it down: the run ended, or none is running.
    public static func end() {
        gate = RunActivityGate()
        shown.end { _ in true }
    }

    /// The same run, also when it was read back after a relaunch.
    nonisolated private static func follows(_ run: RunActivityAttributes, _ startedAt: Date) -> Bool {
        abs(run.startedAt.timeIntervalSince(startedAt)) < 1
    }
}
