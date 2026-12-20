import Foundation
import HealthKit
import Store
import Training
import os

// Runs, walks and hikes other apps save to Apple Health (Strava, Garmin, Nike
// Run Club, Apple Watch): read on each refresh and, once allowed, the moment
// Health has a new one, so a Strava runner's miles count in clubs without
// opening Topset. The same outing saved by two apps comes in once.
extension HealthService {
    private nonisolated static let runLog = Logger(subsystem: "app.topset.Topset", category: "health")
    /// The most runs one refresh saves.
    static let runBatch = 20

    /// Starts listening for new workouts in Health, with background delivery
    /// so iOS wakes Topset for one. Once per launch, and only after the lifter was asked.
    public func watchRuns(onNewRuns: (@MainActor () async -> Void)? = nil) {
        if let onNewRuns { self.onNewRuns = onNewRuns }
        guard isAvailable, hasAsked, runObserver == nil else { return }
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

    /// Saves each run, walk and hike another app recorded that the phone
    /// doesn't have yet, as a finished workout. Leaves out apps the lifter
    /// turned off and a second recording of a run already here. Returns how many came in.
    func importRuns(since: Date, now: Date) async -> Int {
        let log = WorkoutLog(context: container.mainContext)
        let known = log.healthRunIDs(since: since)
        let entries = await RunImport(store: store).runs(
            since: since, now: now, skipping: known, unit: RunUnit(.current))
        // Checked again: a run saved while Health was being read is not saved twice.
        let saved = log.healthRunIDs(since: since)
        let skipped = RunSources.skipped()
        var here = (RunQuery.runs(in: container.mainContext) + RunQuery.runs(in: container.mainContext, walks: true))
            .filter { $0.startedAt >= since.addingTimeInterval(-RunMatch.startWindow) }
            .map { (start: $0.startedAt, metres: $0.metres) }
        // The richest recording first and at most a batch a pass, each save its own short
        // turn on the main actor, so a first import never holds the screen; the rest come next refresh.
        let fresh = entries.filter { entry in
            !saved.contains(entry.health?.id ?? "") && !skipped.contains(entry.health?.source ?? "")
        }
        .sorted { Self.richer($0, than: $1) }
        var kept = 0
        for entry in fresh where kept < Self.runBatch {
            let run = (start: entry.startedAt, metres: entry.metres)
            guard !here.contains(where: { RunMatch.same($0, run) }) else { continue }
            log.logRun(entry)
            here.append(run)
            kept += 1
            await Task.yield()
        }
        if kept > 0 { Diagnostics.note("runs imported", area: "health", ["count": .int(kept)]) }
        if kept < fresh.count {
            Diagnostics.note("runs left out", area: "health", ["count": .int(fresh.count - kept)])
        }
        return kept
    }

    /// Of two recordings of one outing, the one with splits and heart rate
    /// comes in; otherwise newest first.
    private static func richer(_ first: RunEntry, than second: RunEntry) -> Bool {
        let mine = detailScore(first)
        let theirs = detailScore(second)
        return mine == theirs ? first.startedAt > second.startedAt : mine > theirs
    }

    private static func detailScore(_ entry: RunEntry) -> Int {
        (entry.detail?.splits.count ?? 0) + (entry.detail?.avgBpm == nil ? 0 : 1)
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
