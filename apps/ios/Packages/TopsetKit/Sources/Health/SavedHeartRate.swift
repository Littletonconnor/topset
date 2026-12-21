import Foundation
import HealthKit
import Store
import os

/// Heart rate other devices save to Apple Health during a run, read as it
/// arrives. An Apple Watch saves a reading every few minutes, so a lifter
/// wearing one sees a recent heart rate even with nothing paired to the phone.
@MainActor
final class SavedHeartRate {
    private nonisolated static let log = Logger(subsystem: "app.topset.Topset", category: "health")
    private let store = HKHealthStore()
    private var query: HKAnchoredObjectQuery?

    /// Hands on each reading saved from `start` on, oldest first.
    func start(from start: Date, onBeat: @escaping @MainActor (Double, Date) -> Void) {
        guard HKHealthStore.isHealthDataAvailable(), query == nil else { return }
        let handler = Self.handler { bpm, date in
            Task { @MainActor in onBeat(bpm, date) }
        }
        let query = HKAnchoredObjectQuery(
            type: HKQuantityType(.heartRate), predicate: HKQuery.predicateForSamples(withStart: start, end: nil),
            anchor: nil, limit: HKObjectQueryNoLimit, resultsHandler: handler)
        query.updateHandler = handler
        self.query = query
        store.execute(query)
    }

    func stop() {
        if let query { store.stop(query) }
        query = nil
    }

    /// HealthKit calls this off the main thread, so it is built outside the main actor.
    private nonisolated static func handler(_ onBeat: @escaping @Sendable (Double, Date) -> Void)
        -> @Sendable (HKAnchoredObjectQuery, [HKSample]?, [HKDeletedObject]?, HKQueryAnchor?, (any Error)?) -> Void
    {
        { _, samples, _, _, error in
            if let error {
                log.error("Saved heart rate failed: \(error.localizedDescription, privacy: .public)")
                Task { @MainActor in Diagnostics.report(error, area: "health.run_saved_heart") }
                return
            }
            let unit = HKUnit.count().unitDivided(by: .minute())
            let readings = (samples ?? []).compactMap { $0 as? HKQuantitySample }.sorted { $0.endDate < $1.endDate }
            for sample in readings { onBeat(sample.quantity.doubleValue(for: unit), sample.endDate) }
        }
    }
}
