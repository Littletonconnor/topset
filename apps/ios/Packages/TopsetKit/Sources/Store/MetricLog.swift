import Contracts
import Foundation
import SwiftData
import os

/// Writes the days Health reads into the phone's database, off the main
/// thread, and queues the changed ones for the server. A day read again with
/// the same value is left alone, so a re-read sends nothing.
public actor MetricLog {
    let modelContainer: ModelContainer
    /// Made on first use, so off the main thread.
    lazy var modelContext = ModelContext(modelContainer)

    public init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    private static let log = Logger(subsystem: "app.topset.Topset", category: "metrics")

    /// Stores each day, returning how many were new or changed.
    @discardableResult
    public func record(_ records: [MetricRecord], at date: Date = .now) -> Int {
        let ids = records.map(\.externalID)
        let descriptor = FetchDescriptor<BodyMetric>(predicate: #Predicate { ids.contains($0.externalID) })
        let existing = Diagnostics.attempt { try modelContext.fetch(descriptor) } ?? []
        var byID = Dictionary(existing.map { ($0.externalID, $0) }, uniquingKeysWith: { first, _ in first })
        var changed = 0
        for record in records where record.value.isFinite && record.value >= 0 {
            if let row = byID[record.externalID] {
                guard abs(row.value - record.value) > 0.0001 else { continue }
                row.value = record.value
                row.measuredAt = record.measuredAt
                row.updatedAt = date
                row.sentAt = nil
            } else {
                let row = BodyMetric(record, at: date)
                modelContext.insert(row)
                byID[record.externalID] = row
            }
            changed += 1
        }
        guard changed > 0 else { return 0 }
        Outbox.enqueue(.putMetrics, recordID: Outbox.healthMetrics, in: modelContext, at: date)
        do {
            try modelContext.save()
        } catch {
            Self.log.error("Could not save Health days: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "metrics.save")
        }
        return changed
    }
}
