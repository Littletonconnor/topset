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
    nonisolated static let days = 35

    /// True once the lifter has seen Health's own permission sheet.
    public private(set) var hasAsked: Bool
    let store = HKHealthStore()
    let container: ModelContainer
    private let metrics: MetricLog
    let defaults: UserDefaults
    /// The refresh under way, so a second never starts beside it and a screen can wait for it.
    @ObservationIgnored private var reading: Task<Int, Never>?
    /// Wakes Topset when another app saves a run to Health, even when it's closed.
    @ObservationIgnored var runObserver: HKObserverQuery?
    /// Called after runs arrive that way, so they reach friends at once.
    @ObservationIgnored var onNewRuns: (@MainActor () async -> Void)?
    /// The import under way, so a Health wake and a refresh never read and save at once.
    @ObservationIgnored var runImport: Task<Int, Never>?

    public init(container: ModelContainer, defaults: UserDefaults = .standard) {
        self.container = container
        self.defaults = defaults
        hasAsked = defaults.bool(forKey: Self.askedKey)
        metrics = MetricLog(modelContainer: container)
    }

    /// False on devices without Health, such as some iPads.
    public var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    static var readTypes: Set<HKObjectType> {
        runReadTypes.union(WorkoutExport.distanceTypes.map { $0 as HKObjectType })
            .union([HKSeriesType.workoutRoute(), HKQuantityType(.stepCount)])
    }

    /// What Topset asked for when it read only runs and walks. A lifter who
    /// allowed these keeps getting new workouts in the background.
    static let runReadTypes: Set<HKObjectType> = [
        HKQuantityType(.heartRateVariabilitySDNN), HKQuantityType(.restingHeartRate), HKQuantityType(.bodyMass),
        HKQuantityType(.waistCircumference), HKQuantityType(.bodyFatPercentage), HKCategoryType(.sleepAnalysis),
        // Cardio other apps recorded: the workout, its distance and the heart rate during it.
        HKObjectType.workoutType(), HKQuantityType(.distanceWalkingRunning), HKQuantityType(.heartRate),
    ]

    static var shareTypes: Set<HKSampleType> {
        BodyExport.shareTypes.union([HKObjectType.workoutType()]).union(WorkoutExport.distanceTypes)
    }

    /// Whether iOS would still show its Health sheet: never asked, or a type
    /// Topset added since. Once false, access changes only in the Health app.
    public func needsAsking() async -> Bool { await needsAsking(toRead: Self.readTypes) }

    /// The same for only some of what Topset reads.
    func needsAsking(toRead types: Set<HKObjectType>) async -> Bool {
        guard isAvailable else { return false }
        do {
            let status = try await store.statusForAuthorizationRequest(toShare: Self.shareTypes, read: types)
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
        guard await askForAccess() else { return 0 }
        return await refresh()
    }

    /// Shows Health's permission sheet and returns once the lifter answers,
    /// without reading. False when Health is missing or the request failed.
    public func askForAccess() async -> Bool {
        guard isAvailable else { return false }
        do {
            let watch = Stopwatch()
            try await store.requestAuthorization(toShare: Self.shareTypes, read: Self.readTypes)
            // A few ms means iOS had nothing left to ask, so the lifter saw no sheet.
            Diagnostics.note("health asked", area: "health", ["ms": .double(watch.total)])
            defaults.set(true, forKey: Self.askedKey)
            hasAsked = true
            watchRuns()
        } catch {
            Self.log.error("Health access failed: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "health.authorize")
            return false
        }
        return true
    }

    /// Reads recent days and writes unwritten workouts, if the lifter has been
    /// asked. Returns how many days changed, so the caller can schedule sync.
    @discardableResult
    public func refresh(now: Date = .now) async -> Int {
        await startReading(now: now)?.value ?? 0
    }

    /// Starts that read and returns without waiting for it; nil when Health was never asked or is being read already.
    @discardableResult
    public func startReading(now: Date = .now) -> Task<Int, Never>? {
        guard isAvailable, hasAsked, reading == nil else { return nil }
        let task = Task {
            defer { reading = nil }
            return await read(now: now)
        }
        reading = task
        return task
    }

    /// Returns once the read under way is saved; at once when there is none.
    public func finishReading() async {
        _ = await reading?.value
    }

    private func read(now: Date) async -> Int {
        let found = await HealthReader(store: store, calendar: .current).read(days: Self.days, now: now)
        SleepStarts.keep(found.sleepStarts, defaults: defaults)
        let changed = await metrics.record(found.records, at: now)
        let runs = await importRuns(since: now.addingTimeInterval(-Double(Self.days) * 86_400), now: now)
        await exportWorkouts(since: now.addingTimeInterval(-7 * 86_400))
        await exportBody()
        // Last: the first read goes back years, and nothing else should wait for it.
        await readSteps(now: now)
        return changed + runs
    }

    /// Writes each finished workout of the last week that Health does not have yet.
    public func exportWorkouts(since: Date) async {
        guard hasAsked, await store.maySave(HKObjectType.workoutType()) else { return }
        let log = WorkoutLog(context: container.mainContext)
        let export = WorkoutExport(store: store)
        for workout in log.workoutsAwaitingHealth(since: since) {
            // The Watch saves this one itself, with its heart rate and calories.
            if WatchRecordings(defaults: defaults).holds(workout.id, endedAt: workout.endedAt) { continue }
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
