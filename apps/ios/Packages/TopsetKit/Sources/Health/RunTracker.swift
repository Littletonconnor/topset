import Contracts
import CoreLocation
import Foundation
import HealthKit
import Observation
import Store
import Training
import os

/// Tracks a run or walk live. Outside, GPS gives the distance, climb and route
/// with the screen locked. Heart rate comes through a Health workout session
/// from what the lifter wears (AirPods Pro 3, Powerbeats Pro 2) when Health
/// lets Topset save workouts, and straight over Bluetooth from a strap or a
/// Whoop broadcasting. On a treadmill the distance
/// is the steps the phone counts times the lifter's stride, learned from the
/// steps and GPS of their outdoor runs and walks. The session saves nothing
/// to Health: the finished run is written once, as every run is.
@MainActor
@Observable
public final class RunTracker {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "health")

    public let walking: Bool
    public let treadmill: Bool
    public private(set) var track: RunTrack
    /// The lifter turned location off for Topset: an outdoor run can't measure distance.
    public private(set) var locationDenied = false
    /// Heart rate arrives from something the lifter wears.
    public var hasHeartRate: Bool { !track.beats.isEmpty }

    @ObservationIgnored private var started = false
    @ObservationIgnored private var updates: Task<Void, Never>?
    @ObservationIgnored private var service: CLServiceSession?
    @ObservationIgnored private var background: CLBackgroundActivitySession?
    @ObservationIgnored private lazy var store = HKHealthStore()
    @ObservationIgnored private var session: HKWorkoutSession?
    @ObservationIgnored private var builder: HKLiveWorkoutBuilder?
    @ObservationIgnored private var relay: HeartRelay?
    @ObservationIgnored private let stepCounter = StepCounter()
    @ObservationIgnored private let savedHeart = SavedHeartRate()
    @ObservationIgnored private lazy var heartStrap = HeartStrap { [weak self] bpm, date in
        self?.track.add(bpm: bpm, at: date)
    }

    public init(walking: Bool, treadmill: Bool, startedAt: Date = .now) {
        self.walking = walking
        self.treadmill = treadmill
        track = RunTrack(
            startedAt: startedAt, unitMetres: RunUnit(.current).metres,
            stride: treadmill ? StepCounter.stride(walking: walking) : nil)
    }

    /// The treadmill's distance comes from a stride learned outdoors, not yet the phone's own estimate.
    public var strideLearned: Bool { track.stride?.isLearned ?? false }

    /// The exercise the run is saved as.
    public var exerciseID: String { RunExercises.logged(walking: walking, treadmill: treadmill) }

    /// Starts tracking once; a second call does nothing.
    public func start() {
        guard !started else { return }
        started = true
        if !treadmill { followLocation() }
        followHeartRate()
        // A strap or a broadcasting Whoop that Health doesn't read.
        heartStrap.start()
        // A watch's readings in Health fill in when nothing paired streams one.
        savedHeart.start(from: track.startedAt) { [weak self] bpm, date in
            self?.track.add(bpm: bpm, at: date)
        }
        stepCounter.start(from: track.startedAt) { [weak self] steps, metres, date in
            self?.track.add(steps: steps, phoneMetres: metres, at: date)
        }
        Diagnostics.note(
            "run tracking started", area: "health", ["walking": .bool(walking), "treadmill": .bool(treadmill)])
    }

    public func pause() { track.pause(at: .now) }

    public func resume() { track.resume(at: .now) }

    /// Stops tracking and returns the run to save, or nil when it's too short
    /// to keep.
    public func finish() -> RunEntry? {
        let now = Date.now
        let seconds = track.seconds(at: now)
        stop(at: now)
        let metres = track.metres
        if !treadmill { StepCounter.learn(walking: walking, track.stretches) }
        guard metres > 0, seconds >= 1 else {
            Diagnostics.note("run tracking ended empty", area: "health")
            return nil
        }
        let unit = RunUnit(.current)
        let splits =
            treadmill
            ? []
            : track.splits(unitMetres: unit.metres).map {
                RunDetailRecord.Split(meters: $0.metres, seconds: Int($0.seconds), avgBpm: $0.avgBpm)
            }
        let climb = treadmill || track.climb < 1 ? nil : track.climb.rounded()
        let steps = (walking || treadmill) && track.steps > 0 ? track.steps : nil
        let detail = RunDetailRecord(
            avgBpm: track.avgBpm, maxBpm: track.maxBpm, elevationGainM: climb, steps: steps, splits: splits)
        Diagnostics.note(
            "run tracking finished", area: "health",
            ["seconds": .int(Int(seconds)), "splits": .int(splits.count), "with_bpm": .bool(track.avgBpm != nil)])
        return RunEntry(
            exerciseID: exerciseID, startedAt: track.startedAt, metres: metres, seconds: seconds.rounded(),
            detail: detail)
    }

    /// Stops tracking and keeps nothing.
    public func discard() {
        stop(at: .now)
        Diagnostics.note("run tracking discarded", area: "health")
    }

    /// The treadmill's display said `metres`: the stride moves toward what that
    /// makes each step, weighted like a few minutes outside.
    public func correct(to metres: Double, seconds: Double) {
        guard treadmill, track.steps > 0, seconds > 0 else { return }
        let stretch = StepStride.Stretch(
            stepsPerMinute: Double(track.steps) / seconds * 60, metresPerStep: metres / Double(track.steps))
        StepCounter.learn(walking: walking, [stretch], weight: 3)
    }

    private func stop(at date: Date) {
        stepCounter.stop()
        savedHeart.stop()
        heartStrap.stop()
        updates?.cancel()
        updates = nil
        background?.invalidate()
        background = nil
        service?.invalidate()
        service = nil
        guard let session, let builder else { return }
        self.session = nil
        self.builder = nil
        relay = nil
        session.end()
        Task {
            do {
                try await builder.endCollection(at: date)
            } catch {
                Self.log.error("Run session end failed: \(error.localizedDescription, privacy: .public)")
                Diagnostics.report(error, area: "health.run_session")
            }
            builder.discardWorkout()
        }
    }
}

// Where the run's distance and heart rate come from.
extension RunTracker {
    /// GPS fixes for fitness, kept coming with the screen locked.
    private func followLocation() {
        service = CLServiceSession(authorization: .whenInUse)
        background = CLBackgroundActivitySession()
        updates = Task { [weak self] in
            do {
                for try await update in CLLocationUpdate.liveUpdates(.fitness) {
                    guard let self, !Task.isCancelled else { return }
                    self.locationDenied = update.authorizationDenied || update.authorizationDeniedGlobally
                    guard let location = update.location else { continue }
                    self.track.add(
                        RunTrack.Fix(
                            at: location.timestamp, latitude: location.coordinate.latitude,
                            longitude: location.coordinate.longitude, accuracy: location.horizontalAccuracy,
                            altitude: location.verticalAccuracy >= 0 ? location.altitude : nil))
                }
            } catch {
                Self.log.error("Run location failed: \(error.localizedDescription, privacy: .public)")
                Diagnostics.report(error, area: "health.run_location")
            }
        }
    }

    /// A workout session that reads heart rate from what the lifter wears.
    private func followHeartRate() {
        guard HKHealthStore.isHealthDataAvailable(),
            store.authorizationStatus(for: HKObjectType.workoutType()) == .sharingAuthorized
        else { return }
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = walking ? .walking : .running
        configuration.locationType = treadmill ? .indoor : .outdoor
        do {
            let session = try HKWorkoutSession(healthStore: store, configuration: configuration)
            let builder = session.associatedWorkoutBuilder()
            builder.dataSource = HKLiveWorkoutDataSource(healthStore: store, workoutConfiguration: configuration)
            let relay = HeartRelay { [weak self] bpm, date in
                Task { @MainActor in self?.track.add(bpm: bpm, at: date) }
            }
            builder.delegate = relay
            self.session = session
            self.builder = builder
            self.relay = relay
            let start = track.startedAt
            session.startActivity(with: start)
            Task {
                do {
                    try await builder.beginCollection(at: start)
                } catch {
                    Self.log.error("Run session failed: \(error.localizedDescription, privacy: .public)")
                    Diagnostics.report(error, area: "health.run_session")
                }
            }
        } catch {
            Self.log.error("Run session failed: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "health.run_session")
        }
    }
}

/// Hands each new heart rate reading on. HealthKit calls it off the main
/// thread, so it holds no state of the main actor's.
private nonisolated final class HeartRelay: NSObject, HKLiveWorkoutBuilderDelegate, Sendable {
    private let onBeat: @Sendable (Double, Date) -> Void

    init(onBeat: @escaping @Sendable (Double, Date) -> Void) {
        self.onBeat = onBeat
    }

    func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>) {
        let heart = HKQuantityType(.heartRate)
        guard collectedTypes.contains(heart), let statistics = workoutBuilder.statistics(for: heart),
            let quantity = statistics.mostRecentQuantity()
        else { return }
        let bpm = quantity.doubleValue(for: .count().unitDivided(by: .minute()))
        onBeat(bpm, statistics.mostRecentQuantityDateInterval()?.end ?? .now)
    }

    func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}
}
