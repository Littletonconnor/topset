import Contracts
import CoreLocation
import Foundation
import HealthKit
import Observation
import Store
import Training
import os

/// Tracks a run, a walk or any other cardio live. Outside, GPS gives the distance, climb and route
/// with the screen locked. Heart rate comes through a Health workout session
/// from what the lifter wears (AirPods Pro 3, Powerbeats Pro 2) when Health
/// lets Topset save workouts, and straight over Bluetooth from a strap or a
/// Whoop broadcasting. On a treadmill the distance
/// is the steps the phone counts times the lifter's stride, learned from the
/// steps and GPS of their outdoor runs and walks, and it goes on at the belt's
/// pace while the phone feels no steps. A class or a machine is timed, with
/// heart rate and no distance. The session saves nothing
/// to Health: the finished run is written once, as every run is. Every reading
/// is also written to the phone as it arrives (`RunJournalFile`), so a run the
/// app closed on comes back with `reopen`.
@MainActor
@Observable
public final class RunTracker {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "health")

    public let activity: CardioActivity
    /// The lifter's heart rate zones, to sum the time in each once it ends.
    @ObservationIgnored public var zones: HeartZones?
    public private(set) var track: RunTrack
    /// The lifter turned location off for Topset: an outdoor run or ride can't measure distance.
    public private(set) var locationDenied = false
    /// Heart rate arrives from something the lifter wears.
    public var hasHeartRate: Bool { !track.beats.isEmpty }

    @ObservationIgnored private var started = false
    @ObservationIgnored private var updates: Task<Void, Never>?
    @ObservationIgnored var service: CLServiceSession?
    @ObservationIgnored var background: CLBackgroundActivitySession?
    @ObservationIgnored private let journal: RunJournalFile
    @ObservationIgnored private let heartSession = RunHeartSession()
    @ObservationIgnored let stepCounter = StepCounter()
    @ObservationIgnored var ticking: Task<Void, Never>?
    @ObservationIgnored private let savedHeart = SavedHeartRate()
    @ObservationIgnored private lazy var heartStrap = HeartStrap { [weak self] bpm, date in
        self?.record(.beat(bpm: bpm, at: date))
    }
    /// Called after each reading, pause and resume, for what shows the run outside the app.
    @ObservationIgnored public var onChange: (RunTracker) -> Void = { _ in }

    /// A new run, class or other cardio, starting now.
    public init(activity: CardioActivity, startedAt: Date = .now, journal: RunJournalFile) {
        self.activity = activity
        self.journal = journal
        let unitMetres = RunUnit(.current).metres
        track = RunTrack(
            startedAt: startedAt, unitMetres: unitMetres,
            stride: activity.isTreadmill ? StepCounter.stride(walking: activity.isWalk) : nil,
            fastestSpeed: activity.fastestSpeed)
        journal.begin(.init(startedAt: startedAt, activity: activity, unitMetres: unitMetres))
    }

    /// One the app closed on, as it was then.
    init(_ saved: RunJournal, journal: RunJournalFile) {
        activity = saved.header.activity
        track = saved.track
        self.journal = journal
        journal.goOn()
    }

    /// The treadmill's distance comes from a stride learned outdoors, not yet the phone's own estimate.
    public var strideLearned: Bool { track.stride?.isLearned ?? false }

    /// Starts tracking once; a second call does nothing.
    public func start() { start(reopening: false) }

    func start(reopening: Bool) {
        guard !started else { return }
        started = true
        if activity.measure == .gps { followLocation() }
        // Neither reaches the phone through water.
        if !activity.isInWater {
            followHeartRate(reopening: reopening)
            // A strap or a broadcasting Whoop that Health doesn't read.
            heartStrap.start()
        }
        // A watch's readings in Health fill in when nothing paired streams one.
        savedHeart.start(from: track.startedAt) { [weak self] bpm, date in
            self?.record(.beat(bpm: bpm, at: date))
        }
        if activity.isOnFoot {
            stepCounter.start(from: track.startedAt) { [weak self] steps, metres, date in
                self?.record(.steps(total: steps, phoneMetres: metres, at: date))
            }
        }
        if activity.isTreadmill { tick() }
        Diagnostics.note(
            "run tracking started", area: "health",
            ["kind": .name(activity.rawValue), "reopened": .bool(reopening)])
    }

    public func pause() {
        guard !track.isPaused else { return }
        record(.pause(.now))
    }

    public func resume() {
        guard track.isPaused else { return }
        record(.resume(.now))
    }

    /// Moves the track on and writes the event down. While paused, fixes and
    /// beats change nothing, so they aren't kept; nor is a beat already known.
    func record(_ event: RunEvent) {
        let beats = track.beats.count
        let metres = track.metres
        track.apply(event)
        switch event {
        case .fix where track.isPaused: return
        case .beat where track.beats.count == beats: return
        // Most ticks fall between steps and change nothing.
        case .tick where track.metres == metres: return
        default: break
        }
        journal.append(event)
        onChange(self)
    }

    /// The run is saved: its record in progress goes.
    public func saved() { journal.remove() }

    /// Stops tracking and returns the run to save, or nil when it's too short
    /// to keep. Its record stays on the phone until `saved()`.
    public func finish() -> RunEntry? {
        let now = Date.now
        let seconds = track.seconds(at: now)
        stop(at: now)
        let metres = track.metres
        let outside = activity.measure == .gps
        if activity.isOnFoot, outside { StepCounter.learn(walking: activity.isWalk, track.stretches) }
        // A display typed along the way teaches the stride here; one typed on the summary, in `correct`.
        learn(track.treadmillStretch())
        guard seconds >= 1, metres > 0 || !activity.isOnFoot else {
            journal.remove()
            Diagnostics.note("run tracking ended empty", area: "health")
            return nil
        }
        let unit = RunUnit(.current)
        let splits =
            activity.isOnFoot && outside
            ? track.splits(unitMetres: unit.metres).map {
                RunDetailRecord.Split(meters: $0.metres, seconds: Int($0.seconds), avgBpm: $0.avgBpm)
            } : []
        let climb = !outside || track.climb < 1 ? nil : track.climb.rounded()
        let steps = (activity.isWalk || activity.isTreadmill) && track.steps > 0 ? track.steps : nil
        let detail = RunDetailRecord(
            avgBpm: track.avgBpm, maxBpm: track.maxBpm, elevationGainM: climb, steps: steps,
            zoneSeconds: zones?.seconds(track.beats, through: seconds), splits: splits)
        Diagnostics.note(
            "run tracking finished", area: "health",
            ["seconds": .int(Int(seconds)), "splits": .int(splits.count), "with_bpm": .bool(track.avgBpm != nil)])
        return RunEntry(
            exerciseID: activity.exerciseID, startedAt: track.startedAt, metres: metres, seconds: seconds.rounded(),
            detail: detail, route: outside ? RunRoute(track) : nil)
    }

    /// Stops tracking and keeps nothing.
    public func discard() {
        stop(at: .now)
        journal.remove()
        Diagnostics.note("run tracking discarded", area: "health")
    }

    private func stop(at date: Date) {
        onChange = { _ in }
        ticking?.cancel()
        ticking = nil
        stepCounter.stop()
        savedHeart.stop()
        heartStrap.stop()
        updates?.cancel()
        updates = nil
        background?.invalidate()
        background = nil
        service?.invalidate()
        service = nil
        heartSession.end(at: date)
    }
}

// Where the run's distance and heart rate come from.
extension RunTracker {
    /// GPS fixes for fitness, kept coming with the screen locked. A reopened
    /// run already holds both sessions.
    private func followLocation() {
        if service == nil { service = CLServiceSession(authorization: .whenInUse) }
        if background == nil { background = CLBackgroundActivitySession() }
        updates = Task { [weak self] in
            do {
                for try await update in CLLocationUpdate.liveUpdates(.fitness) {
                    guard let self, !Task.isCancelled else { return }
                    self.locationDenied = update.authorizationDenied || update.authorizationDeniedGlobally
                    guard let location = update.location else { continue }
                    self.record(
                        .fix(
                            RunTrack.Fix(
                                at: location.timestamp, latitude: location.coordinate.latitude,
                                longitude: location.coordinate.longitude, accuracy: location.horizontalAccuracy,
                                altitude: location.verticalAccuracy >= 0 ? location.altitude : nil)))
                }
            } catch {
                Self.log.error("Run location failed: \(error.localizedDescription, privacy: .public)")
                Diagnostics.report(error, area: "health.run_location")
            }
        }
    }

    /// A workout session that reads heart rate from what the lifter wears.
    private func followHeartRate(reopening: Bool) {
        let configuration = HKWorkoutConfiguration()
        let kind = CardioKind(exerciseID: activity.exerciseID, tracking: .distanceTime) ?? .other
        configuration.activityType = WorkoutExport.activityType(kind)
        configuration.locationType = activity.measure == .gps ? .outdoor : .indoor
        heartSession.start(configuration, at: track.startedAt, reopening: reopening) { [weak self] bpm, date in
            self?.record(.beat(bpm: bpm, at: date))
        }
    }
}
