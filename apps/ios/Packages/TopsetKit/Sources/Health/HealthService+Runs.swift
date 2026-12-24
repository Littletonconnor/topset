import Contracts
import Foundation
import HealthKit
import Store
import SwiftData
import Training
import os

// Runs, walks, rides, classes and swims other apps save to Apple Health (Strava,
// Garmin, Peloton, Apple Watch): read on each refresh and, once allowed, the moment
// Health has a new one, so a Strava runner's miles count in clubs without
// opening Topset. The same outing saved by two apps comes in once.
extension HealthService {
    private nonisolated static let runLog = Logger(subsystem: "app.topset.Topset", category: "health")
    /// The most runs one refresh saves.
    static let runBatch = 20

    /// Starts listening for new workouts in Health, with background delivery
    /// so iOS wakes Topset for one. Once per launch, and only after the lifter
    /// was asked for runs: a lifter who allowed Health before Topset read runs
    /// sees Health's sheet first (Settings > Health), and `requestAccess` calls
    /// this again once they have.
    public func watchRuns(onNewRuns: (@MainActor () async -> Void)? = nil) {
        if let onNewRuns { self.onNewRuns = onNewRuns }
        guard isAvailable, hasAsked, runObserver == nil else { return }
        Task {
            guard await !needsAsking(toRead: Self.runReadTypes), runObserver == nil else { return }
            startRunObserver()
        }
    }

    private func startRunObserver() {
        let query = HKObserverQuery(
            sampleType: HKObjectType.workoutType(), predicate: nil,
            updateHandler: Self.observed { [weak self] finished in
                Task { @MainActor in
                    await self?.runsArrived()
                    finished()
                }
            })
        runObserver = query
        store.execute(query)
        store.enableBackgroundDelivery(for: HKObjectType.workoutType(), frequency: .immediate) { ok, error in
            Self.delivery(ok, error)
        }
    }

    /// Health saw a new workout: reads the last few days for runs and hands
    /// them on, returning once they are saved and sent.
    private func runsArrived() async {
        let now = Date.now
        let count = await importRuns(since: now.addingTimeInterval(-3 * 86_400), now: now)
        if count > 0 { await onNewRuns?() }
    }

    /// Saves each run, class or other cardio another app recorded that the phone
    /// doesn't have yet, as a finished workout. Leaves out apps the lifter
    /// turned off; of two recordings of one outing keeps the richer, even when
    /// it arrives later. Runs tracked here get the heart rate Health has gained
    /// since. Returns how many came in or changed. One import at a time: a
    /// second waits for the first, so one outing is never saved twice.
    func importRuns(since: Date, now: Date) async -> Int {
        let previous = runImport
        let task = Task { @MainActor in
            _ = await previous?.value
            return await self.importRunsNow(since: since, now: now)
        }
        runImport = task
        return await task.value
    }

    private func importRunsNow(since: Date, now: Date) async -> Int {
        let log = WorkoutLog(context: container.mainContext)
        let known = log.healthRunIDs(since: since)
        let zones = HeartZones(birthYear: Profile(context: container.mainContext).current()?.birthYear, now: now)
        let entries = await RunImport(store: store, unit: RunUnit(.current), zones: zones).runs(
            since: since, now: now, skipping: known)
        // Checked again: a run saved while Health was being read is not saved twice.
        let saved = log.healthRunIDs(since: since)
        let skipped = RunSources.skipped()
        // A class can be under way before `since` and still overlap the first one read.
        let here = RunQuery.cardio(in: container.mainContext, since: since.addingTimeInterval(-3 * 3600))
        let lifting = log.liftingTimes(since: since.addingTimeInterval(-6 * 3600), now: now)
        let fresh = entries.filter { entry in
            !saved.contains(entry.health?.id ?? "") && !skipped.contains(entry.health?.source ?? "")
                && !Self.isLifting(entry, during: lifting)
        }
        let plan = RunMatch.plan(
            fresh: fresh.map {
                RunRecording(
                    start: $0.startedAt, metres: $0.metres, seconds: $0.seconds,
                    isOnFoot: CardioExercises.isOnFoot($0.exerciseID),
                    detail: Self.detailScore($0.detail, metres: $0.metres), replaceable: true)
            },
            here: here.map {
                RunRecording(
                    start: $0.startedAt, metres: $0.metres, seconds: $0.seconds ?? 0, isOnFoot: $0.isOnFoot,
                    detail: Self.detailScore($0.detail, metres: $0.metres), replaceable: $0.source != nil)
            },
            limit: Self.runBatch)
        for index in plan.replace {
            if let old = log.workout(here[index].workoutID) { log.delete(old) }
        }
        // Each save its own short turn on the main actor, so a first import
        // never holds the screen; the rest come next refresh.
        for index in plan.save {
            log.logRun(fresh[index])
            await Task.yield()
        }
        let kept = plan.save.count
        let filled = await LateHeartRate(store: store, log: log, zones: zones).fill(now: now)
        if kept > 0 {
            Diagnostics.note(
                "runs imported", area: "health", ["count": .int(kept), "replaced": .int(plan.replace.count)])
        }
        return kept + filled
    }

    /// Splits plus one each for heart rate and a distance: of two recordings of one outing, the higher comes in.
    private static func detailScore(_ detail: RunDetailRecord?, metres: Double) -> Int {
        (detail?.splits.count ?? 0) + (detail?.avgBpm == nil ? 0 : 1) + (metres > 0 ? 1 : 0)
    }

    /// A watch left on "HIIT" or "Mixed cardio" beside a workout logged here
    /// recorded the lifting, not a class.
    private static func isLifting(_ entry: RunEntry, during lifting: [DateInterval]) -> Bool {
        guard ["hiit-class", "mixed-cardio"].contains(entry.exerciseID) else { return false }
        let entryTime = DateInterval(start: entry.startedAt, duration: entry.seconds)
        return lifting.contains { workout in
            (workout.intersection(with: entryTime)?.duration ?? 0) >= entry.seconds * RunMatch.overlapShare
        }
    }

    /// HealthKit calls these off the main thread, so they are built outside the main actor.
    /// Health may suspend Topset once `done` runs, so it waits on this queue
    /// (not the main thread) until the runs are saved and sent, at most 25 s.
    private nonisolated static func observed(
        _ onChange: @escaping @Sendable (_ finished: @escaping @Sendable () -> Void) -> Void
    ) -> @Sendable (HKObserverQuery, @escaping HKObserverQueryCompletionHandler, (any Error)?) -> Void {
        { _, done, error in
            if let error {
                runLog.error("Run observer failed: \(error.localizedDescription, privacy: .public)")
                Task { @MainActor in Diagnostics.report(error, area: "health.run_observer") }
            } else {
                let finished = DispatchSemaphore(value: 0)
                onChange { finished.signal() }
                if finished.wait(timeout: .now() + 25) == .timedOut {
                    runLog.error("Run import outlasted the background wake")
                }
            }
            done()
        }
    }

    private nonisolated static func delivery(_ ok: Bool, _ error: (any Error)?) {
        guard !ok, let error else { return }
        runLog.error("Run background delivery failed: \(error.localizedDescription, privacy: .public)")
        Task { @MainActor in Diagnostics.report(error, area: "health.run_delivery") }
    }
}
