import Foundation
import HealthKit
import Store
import os

/// A Health workout session that reads heart rate during a run or walk from
/// what the lifter wears, when Health lets Topset save workouts. It saves
/// nothing to Health: the finished run is written once, as every run is.
@MainActor
final class RunHeartSession {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "health")
    private lazy var store = HKHealthStore()
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?
    private var relay: HeartRelay?
    /// What the session being started is for.
    private var configuration: HKWorkoutConfiguration?
    /// Bumped at each start and end, so a session handed back late is let go.
    private var generation = 0

    /// Starts a session. After a crash iOS may still hold the last one, so a
    /// reopened run asks for that first and starts its own when there is none.
    /// Returns at once: a slow answer from Health never holds up the run's screen.
    func start(
        _ configuration: HKWorkoutConfiguration, at start: Date, reopening: Bool,
        onBeat: @escaping @MainActor (Double, Date) -> Void
    ) {
        relay = HeartRelay { bpm, date in Task { @MainActor in onBeat(bpm, date) } }
        self.configuration = configuration
        generation += 1
        let mine = generation
        Task {
            guard await store.maySave(HKObjectType.workoutType()), generation == mine else { return }
            if reopening { recover(at: start) } else { begin(configuration, at: start) }
        }
    }

    private func recover(at start: Date) {
        let mine = generation
        store.recoverActiveWorkoutSession { @Sendable [weak self] recovered, error in
            if let error {
                Task { @MainActor in Diagnostics.report(error, area: "health.run_session_recover") }
            }
            Task { @MainActor in
                guard let self, self.generation == mine, let configuration = self.configuration else {
                    recovered?.end()
                    return
                }
                if let recovered, recovered.workoutConfiguration.activityType == configuration.activityType {
                    self.follow(recovered, configuration)
                } else {
                    // One left from lifting can't read this run.
                    recovered?.end()
                    self.begin(configuration, at: start)
                }
            }
        }
    }

    func end(at date: Date) {
        generation += 1
        relay = nil
        guard let session, let builder else { return }
        self.session = nil
        self.builder = nil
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

    private func begin(_ configuration: HKWorkoutConfiguration, at start: Date) {
        do {
            let session = try HKWorkoutSession(healthStore: store, configuration: configuration)
            let builder = follow(session, configuration)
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

    @discardableResult
    private func follow(_ session: HKWorkoutSession, _ configuration: HKWorkoutConfiguration) -> HKLiveWorkoutBuilder {
        let builder = session.associatedWorkoutBuilder()
        builder.dataSource = HKLiveWorkoutDataSource(healthStore: store, workoutConfiguration: configuration)
        builder.delegate = relay
        self.session = session
        self.builder = builder
        return builder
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
