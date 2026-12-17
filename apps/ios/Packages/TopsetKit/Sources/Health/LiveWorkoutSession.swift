import Foundation
import HealthKit
import Store
import os

/// A Health workout session while a workout runs. iOS keeps an app with a
/// running workout session going when the phone locks, so Topset is awake
/// when a rest ends and its Live Activity can sound it, offline and without
/// a server. Started only when the lifter wants that sound and Health may
/// save workouts; otherwise there is none, and the Live Activity still
/// turns to Rest over on its own, silently. The session saves nothing: the
/// finished workout is written to Health as before, once.
@MainActor
public final class LiveWorkoutSession {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "health")
    private let store = HKHealthStore()
    private var session: HKWorkoutSession?
    private var workoutID: String?

    public init() {}

    /// Runs a session for `workoutID`, started at `startedAt`, or ends the
    /// running one when there is no workout or the sound isn't wanted.
    public func follow(workoutID: String?, startedAt: Date?, wanted: Bool) {
        guard wanted, let workoutID, let startedAt, Self.mayRun(store) else {
            end()
            return
        }
        guard workoutID != self.workoutID else { return }
        end()
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .traditionalStrengthTraining
        configuration.locationType = .indoor
        do {
            let session = try HKWorkoutSession(healthStore: store, configuration: configuration)
            session.startActivity(with: startedAt)
            self.session = session
            self.workoutID = workoutID
            Diagnostics.note("workout session started", area: "health")
        } catch {
            Self.log.error("Workout session failed: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "health.workout_session")
        }
    }

    /// Ends the running session, if any.
    public func end() {
        session?.end()
        session = nil
        workoutID = nil
    }

    /// Health is on this phone and the lifter let Topset save workouts to it.
    private static func mayRun(_ store: HKHealthStore) -> Bool {
        HKHealthStore.isHealthDataAvailable()
            && store.authorizationStatus(for: HKObjectType.workoutType()) == .sharingAuthorized
    }
}
