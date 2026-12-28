import Foundation
import HealthKit
import Store
import os

/// A Health workout session while a workout runs. iOS keeps an app with a
/// running workout session going when the phone locks, so Topset stays
/// awake between sets. The end of a rest sounds either way: that is a
/// scheduled notification iOS delivers itself. Started only when the lifter
/// wants that sound and Health may save workouts. The session saves
/// nothing: the finished workout is written to Health as before, once.
@MainActor
public final class LiveWorkoutSession {
    private nonisolated static let log = Logger(subsystem: "app.topset.Topset", category: "health")
    /// Made on first use, never at launch: most launches have no workout.
    private lazy var store = HKHealthStore()
    private var session: HKWorkoutSession?
    private var workoutID: String?
    private var starting: Task<Void, Never>?

    /// Cheap: touches no HealthKit, so a view may hold one from launch.
    public init() {}

    /// Whether a Health workout session is running now.
    public var isRunning: Bool { session != nil }

    /// Runs a session for `workoutID`, started at `startedAt`, or ends the
    /// running one when there is no workout or the sound isn't wanted. Returns
    /// at once: HealthKit is asked off the main thread, so a slow answer never
    /// holds up the screen.
    public func follow(workoutID: String?, startedAt: Date?, wanted: Bool) {
        guard wanted, let workoutID, let startedAt else {
            end()
            return
        }
        guard workoutID != self.workoutID else { return }
        end()
        self.workoutID = workoutID
        starting = Task { [weak self] in
            guard let store = self?.store, let session = await Self.start(in: store, at: startedAt) else { return }
            // Finished, discarded or swapped for another workout while Health was answering.
            guard !Task.isCancelled, let self, self.workoutID == workoutID else {
                session.end()
                return
            }
            self.session = session
            Diagnostics.note("workout session started", area: "health")
        }
    }

    /// A running session, or nil when Health is missing or the lifter doesn't let Topset save workouts to it.
    @concurrent
    private nonisolated static func start(in store: HKHealthStore, at startedAt: Date) async -> HKWorkoutSession? {
        guard await store.maySave(HKObjectType.workoutType()), !Task.isCancelled else { return nil }
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .traditionalStrengthTraining
        configuration.locationType = .indoor
        do {
            let session = try HKWorkoutSession(healthStore: store, configuration: configuration)
            session.startActivity(with: startedAt)
            return session
        } catch {
            log.error("Workout session failed: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "health.workout_session")
            return nil
        }
    }

    /// Ends the running session, if any.
    public func end() {
        starting?.cancel()
        starting = nil
        session?.end()
        session = nil
        workoutID = nil
    }
}
