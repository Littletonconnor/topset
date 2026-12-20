import Contracts
import Foundation
import HealthKit
import Observation
import Store
import SwiftData
import Training
import os

/// Apple Health for the rest of the app: asks for access when the lifter taps
/// a button that says why, reads recent days into the phone's database on
/// launch and on return to the app, and writes finished workouts and the body
/// weight, waist and body fat the lifter types back.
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
        HKQuantityType(.waistCircumference), HKQuantityType(.bodyFatPercentage), HKCategoryType(.sleepAnalysis),
        // Runs other apps recorded: the workout, its distance and the heart rate during it.
        HKObjectType.workoutType(), HKQuantityType(.distanceWalkingRunning), HKQuantityType(.heartRate),
    ]

    static var shareTypes: Set<HKSampleType> {
        BodyExport.shareTypes.union([HKObjectType.workoutType()]).union(WorkoutExport.distanceTypes)
    }

    /// Whether iOS would still show its Health sheet: never asked, or a type
    /// Topset added since. Once false, access changes only in the Health app.
    public func needsAsking() async -> Bool {
        guard isAvailable else { return false }
        do {
            let status = try await store.statusForAuthorizationRequest(toShare: Self.shareTypes, read: Self.readTypes)
            return status == .shouldRequest
        } catch {
            Self.log.error("Health request status failed: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "health.request_status")
            return !hasAsked
        }
    }

    /// Shows Health's permission sheet, then reads at once. Returns how many days changed.
    @discardableResult
    public func requestAccess() async -> Int {
        guard isAvailable else { return 0 }
        do {
            try await store.requestAuthorization(toShare: Self.shareTypes, read: Self.readTypes)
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
        let runs = await importRuns(since: now.addingTimeInterval(-Double(Self.days) * 86_400), now: now)
        await exportWorkouts(since: now.addingTimeInterval(-7 * 86_400))
        await exportBody()
        lastRead = now
        return changed + runs
    }

    /// The most runs one refresh saves.
    static let runBatch = 20

    /// Saves each run, walk and hike another app recorded that the phone doesn't have yet,
    /// as a finished workout. Returns how many came in.
    func importRuns(since: Date, now: Date) async -> Int {
        let log = WorkoutLog(context: container.mainContext)
        let known = log.healthRunIDs(since: since)
        let entries = await RunImport(store: store).runs(
            since: since, now: now, skipping: known, unit: RunUnit(.current))
        // Checked again: a run saved while Health was being read is not saved twice.
        let saved = log.healthRunIDs(since: since)
        // Newest first and at most a batch a pass, each save its own short turn on
        // the main actor, so a first import never holds the screen; the rest come next refresh.
        let fresh = entries.filter { !saved.contains($0.health?.id ?? "") }
            .sorted { $0.startedAt > $1.startedAt }
            .prefix(Self.runBatch)
        for entry in fresh {
            log.logRun(entry)
            await Task.yield()
        }
        if !fresh.isEmpty { Diagnostics.note("runs imported", area: "health", ["count": .int(fresh.count)]) }
        return fresh.count
    }

    /// Writes each finished workout of the last week that Health does not have yet.
    public func exportWorkouts(since: Date) async {
        guard isAvailable, hasAsked,
            store.authorizationStatus(for: HKObjectType.workoutType()) == .sharingAuthorized
        else { return }
        let log = WorkoutLog(context: container.mainContext)
        let export = WorkoutExport(store: store)
        for workout in log.workoutsAwaitingHealth(since: since) {
            // A run on its own goes to Health as a run only, not inside a strength workout.
            let cardio = CardioSession.of(workout)
            if cardio.count == workout.exercises.count, cardio.count == 1, let run = cardio.first {
                if let id = await export.write(run) { log.recordHealthWorkout(workout, id: id) }
                continue
            }
            guard let end = workout.endedAt,
                let id = await export.write(name: workout.name, id: workout.id, start: workout.startedAt, end: end)
            else { continue }
            // Cardio goes beside the lifting workout, one Health workout per
            // exercise, tried once: a failure is reported and not retried, so
            // a locked store never makes every sync try again.
            for cardio in CardioSession.of(workout) { await export.write(cardio) }
            log.recordHealthWorkout(workout, id: id)
        }
    }

    /// Writes each body entry the lifter typed that Health does not have yet,
    /// and removes the ones they deleted. Runs on refresh and after each entry.
    public func exportBody() async {
        guard isAvailable, hasAsked else { return }
        let log = BodyLog(context: container.mainContext)
        let export = BodyExport(store: store)
        for row in log.awaitingHealth() {
            guard let kind = row.kind else { continue }
            let version = row.updatedAt
            let done = await export.sync(
                BodyExport.Entry(
                    kind: kind, value: row.value, measuredAt: row.measuredAt, id: row.externalID, version: version,
                    deleted: row.deletedAt != nil))
            // An entry changed while Health was writing waits for the next pass.
            if done, row.updatedAt == version { log.recordHealthSync(row) }
        }
    }
}
