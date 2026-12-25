import Foundation
import HealthKit
import Observation
import os

/// The Health workout session on the Watch: heart rate and calories while the
/// workout runs, and one entry in Apple Health at the end. It also keeps
/// Topset on screen when the wrist comes up. Logging goes on without it when
/// the lifter says no to Health.
@Observable
final class HeartSession: NSObject {
    private static let logger = Logger(subsystem: "app.topset.Topset", category: "watch-health")

    private(set) var bpm: Int?
    private(set) var averageBpm: Int?
    private(set) var calories: Int?
    /// True once the entry is in Apple Health.
    private(set) var isSaved = false
    /// The workout being measured, from the moment it is asked for.
    private(set) var workoutID: String?
    @ObservationIgnored private let store = HKHealthStore()
    @ObservationIgnored private var session: HKWorkoutSession?
    @ObservationIgnored private var builder: HKLiveWorkoutBuilder?

    enum Start {
        case measuring
        /// The lifter said no to Health, or it is already measuring.
        case notNow
        case failed
    }

    /// Starts measuring, or goes on after the app closed mid-workout. Refused
    /// or failed, it isn't tried again for this workout.
    func begin(_ workoutID: String, at date: Date) async -> Start {
        guard self.workoutID == nil else { return .notNow }
        self.workoutID = workoutID
        clear()
        let heart = HKQuantityType(.heartRate)
        let energy = HKQuantityType(.activeEnergyBurned)
        // Nothing to recover is the usual answer, and no failure.
        if let running = try? await store.recoverActiveWorkoutSession() {
            adopt(running)
            return .measuring
        }
        do {
            try await store.requestAuthorization(
                toShare: [HKObjectType.workoutType(), energy], read: [heart, energy, HKObjectType.workoutType()])
            guard store.authorizationStatus(for: HKObjectType.workoutType()) == .sharingAuthorized,
                self.workoutID == workoutID
            else { return .notNow }
            let configuration = HKWorkoutConfiguration()
            configuration.activityType = .traditionalStrengthTraining
            configuration.locationType = .indoor
            let session = try HKWorkoutSession(healthStore: store, configuration: configuration)
            adopt(session)
            session.startActivity(with: date)
            try await builder?.beginCollection(at: date)
            return .measuring
        } catch {
            Self.logger.error("Session not started: \(error.localizedDescription, privacy: .public)")
            session?.end()
            session = nil
            builder = nil
            return .failed
        }
    }

    private func adopt(_ session: HKWorkoutSession) {
        let builder = session.associatedWorkoutBuilder()
        builder.delegate = self
        builder.dataSource = HKLiveWorkoutDataSource(
            healthStore: store, workoutConfiguration: session.workoutConfiguration)
        self.session = session
        self.builder = builder
    }

    /// A session taken off this one, to save or throw away.
    struct Measured {
        let workoutID: String
        let session: HKWorkoutSession
        let builder: HKLiveWorkoutBuilder
    }

    /// Lets go of the workout, so the next can start; nil when nothing was measured.
    func release() -> Measured? {
        defer {
            session = nil
            builder = nil
            workoutID = nil
        }
        guard let workoutID, let session, let builder else { return nil }
        return Measured(workoutID: workoutID, session: session, builder: builder)
    }

    /// Stops measuring. With a name the workout goes to Apple Health, tagged
    /// with Topset's id so the phone knows it; without one it is thrown away.
    /// Returns its id there.
    func end(_ measured: Measured, savingAs name: String?, at date: Date = .now) async -> UUID? {
        let (session, builder) = (measured.session, measured.builder)
        defer { session.end() }
        guard let name else {
            builder.discardWorkout()
            return nil
        }
        do {
            session.stopActivity(with: date)
            try await builder.endCollection(at: date)
            try await builder.addMetadata([
                HKMetadataKeyExternalUUID: measured.workoutID, HKMetadataKeyWorkoutBrandName: name,
            ])
            let saved = try await builder.finishWorkout()?.uuid
            isSaved = saved != nil
            return saved
        } catch {
            Self.logger.error("Workout not saved to Health: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    /// Forgets the last workout's figures.
    func clear() {
        bpm = nil
        averageBpm = nil
        calories = nil
        isSaved = false
    }

    private func show(_ figures: Figures) {
        guard builder != nil else { return }
        bpm = figures.bpm ?? bpm
        averageBpm = figures.averageBpm ?? averageBpm
        calories = figures.calories ?? calories
    }

    nonisolated struct Figures: Sendable {
        var bpm: Int?
        var averageBpm: Int?
        var calories: Int?
    }
}

/// HealthKit calls these off the main thread.
extension HeartSession: HKLiveWorkoutBuilderDelegate {
    nonisolated func workoutBuilder(
        _ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>
    ) {
        let beats = HKUnit.count().unitDivided(by: .minute())
        let heart = workoutBuilder.statistics(for: HKQuantityType(.heartRate))
        let energy = workoutBuilder.statistics(for: HKQuantityType(.activeEnergyBurned))
        let figures = Figures(
            bpm: heart?.mostRecentQuantity().map { Int($0.doubleValue(for: beats).rounded()) },
            averageBpm: heart?.averageQuantity().map { Int($0.doubleValue(for: beats).rounded()) },
            calories: energy?.sumQuantity().map { Int($0.doubleValue(for: .kilocalorie()).rounded()) })
        Task { @MainActor in show(figures) }
    }

    nonisolated func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}
}
