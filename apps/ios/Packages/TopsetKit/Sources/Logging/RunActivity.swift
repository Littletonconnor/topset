import Activities
import ActivityKit
import Foundation
import Store
import Training
import UIKit
import os

/// The run, class or other cardio being tracked, on the Lock Screen and in the Dynamic
/// Island. Started with the run, brought up to date as readings arrive, ended
/// when the run is saved or discarded.
public enum RunActivity {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "live-activity")
    private static var gate = RunActivityGate()
    /// The run one was already started for: a lifter who swiped it away doesn't get it back.
    private static var startedFor: Date?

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
        if Activity<RunActivityAttributes>.activities.contains(where: { follows($0.attributes, startedAt) }) {
            Task { await update(startedAt: startedAt, to: content) }
            return
        }
        guard startedFor != startedAt, ActivityAuthorizationInfo().areActivitiesEnabled,
            UIApplication.shared.applicationState != .background
        else { return }
        do {
            let attributes = RunActivityAttributes(
                startedAt: startedAt, walking: activity.isWalk, treadmill: activity.isTreadmill,
                exerciseID: activity.exerciseID, name: activity.title)
            _ = try Activity.request(attributes: attributes, content: content)
            startedFor = startedAt
        } catch {
            Self.log.error("Could not start the run's Live Activity: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "live-activity.start-run")
        }
    }

    /// Takes it down: the run ended, or none is running.
    public static func end() {
        gate = RunActivityGate()
        Task { await endAll() }
    }

    /// The same run, also when it was read back after a relaunch.
    nonisolated private static func follows(_ run: RunActivityAttributes, _ startedAt: Date) -> Bool {
        abs(run.startedAt.timeIntervalSince(startedAt)) < 1
    }

    // ActivityKit's activities are not Sendable, so they are looked up and
    // ended or updated in one place off the main actor, never handed across.

    @concurrent nonisolated private static func endAll() async {
        for activity in Activity<RunActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    @concurrent nonisolated private static func update(
        startedAt: Date, to content: ActivityContent<RunActivityAttributes.ContentState>
    ) async {
        for activity in Activity<RunActivityAttributes>.activities where follows(activity.attributes, startedAt) {
            await activity.update(content)
        }
    }
}
