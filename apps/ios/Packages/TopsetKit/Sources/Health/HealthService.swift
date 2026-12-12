import Contracts
import Foundation
import HealthKit
import Observation
import Store
import SwiftData
import os

/// Apple Health for the rest of the app: asks for access when the lifter taps
/// a button that says why, reads recent days into the phone's database on
/// launch and on return to the app, and writes finished workouts back.
/// Screens never call HealthKit; they read the stored days. On the main
/// actor (the target's default, stated here): HealthKit's queries suspend
/// off it, days are written by the `MetricLog` actor, and only the week's
/// handful of finished workouts is read here.
@MainActor
@Observable
public final class HealthService {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "health")
    /// Set once the lifter has been asked, so reads never start unasked.
    static let askedKey = "health.asked"
    /// Days read on each refresh: readiness's 30-day baseline, today, and a margin.
    static let days = 35

    public private(set) var lastRead: Date?
    /// True once the lifter has seen Health's own permission sheet.
    public private(set) var hasAsked: Bool
    private let store = HKHealthStore()
    private let container: ModelContainer
    private let metrics: MetricLog
    private let defaults: UserDefaults
    private var reading = false

    public init(container: ModelContainer, defaults: UserDefaults = .standard) {
        self.container = container
        self.defaults = defaults
        hasAsked = defaults.bool(forKey: Self.askedKey)
        metrics = MetricLog(modelContainer: container)
    }

    /// False on devices without Health, such as some iPads.
    public var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    static let readTypes: Set<HKObjectType> = [
        HKQuantityType(.heartRateVariabilitySDNN), HKQuantityType(.restingHeartRate), HKQuantityType(.bodyMass),
        HKCategoryType(.sleepAnalysis),
    ]

    /// Shows Health's permission sheet, then reads at once. Returns how many days changed.
    @discardableResult
    public func requestAccess() async -> Int {
        guard isAvailable else { return 0 }
        do {
            try await store.requestAuthorization(toShare: [HKObjectType.workoutType()], read: Self.readTypes)
            defaults.set(true, forKey: Self.askedKey)
            hasAsked = true
        } catch {
            Self.log.error("Health access failed: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "health.authorize")
            return 0
        }
        return await refresh()
    }

    /// Reads recent days and writes unwritten workouts, if the lifter has been
    /// asked. Returns how many days changed, so the caller can schedule sync.
    @discardableResult
    public func refresh(now: Date = .now) async -> Int {
        guard isAvailable, hasAsked, !reading else { return 0 }
        reading = true
        defer { reading = false }
        let records = await HealthReader(store: store, calendar: .current).read(days: Self.days, now: now)
        let changed = await metrics.record(records, at: now)
        await exportWorkouts(since: now.addingTimeInterval(-7 * 86_400))
        lastRead = now
        return changed
    }

    /// Writes each finished workout of the last week that Health does not have yet.
    public func exportWorkouts(since: Date) async {
        guard isAvailable, hasAsked,
            store.authorizationStatus(for: HKObjectType.workoutType()) == .sharingAuthorized
        else { return }
        let log = WorkoutLog(context: container.mainContext)
        let export = WorkoutExport(store: store)
        for workout in log.workoutsAwaitingHealth(since: since) {
            guard let end = workout.endedAt,
                let id = await export.write(name: workout.name, id: workout.id, start: workout.startedAt, end: end)
            else { continue }
            log.recordHealthWorkout(workout, id: id)
        }
    }
}
