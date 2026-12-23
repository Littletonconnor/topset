import APIClient
import Contracts
import Foundation
import SwiftData
import os

extension SyncEngine {
    /// Sends every unsent day, Apple Health's and the lifter's own each under
    /// its provider, in batches the API accepts, marking each batch sent as it
    /// lands. A day that changed while its batch was out stays unsent, so its
    /// newer value goes next time.
    func sendMetrics(using api: TopsetAPI) async throws {
        let unsent = Diagnostics.attempt { try modelContext.fetch(MetricQuery.unsent()) } ?? []
        for (provider, rows) in Dictionary(grouping: unsent, by: \.provider).sorted(by: { $0.key < $1.key }) {
            var start = 0
            while start < rows.count {
                let batch = Array(rows[start..<min(start + MetricBatchRecord.limit, rows.count)])
                let sent = Dictionary(
                    batch.map { ($0.externalID, $0.updatedAt) }, uniquingKeysWith: { first, _ in first })
                try await api.saveMetrics(MetricBatchRecord(provider: provider, metrics: batch.compactMap(\.record)))
                markSent(sent)
                start += MetricBatchRecord.limit
            }
        }
    }

    /// Stamps the days the server took, reading through a fresh context like
    /// `acknowledge`, so a change made meanwhile is seen and kept unsent.
    private func markSent(_ sent: [String: Date]) {
        let fresh = ModelContext(modelContainer)
        let ids = Array(sent.keys)
        let descriptor = FetchDescriptor<BodyMetric>(predicate: #Predicate { ids.contains($0.externalID) })
        let rows = Diagnostics.attempt { try fresh.fetch(descriptor) } ?? []
        let now = Date.now
        for row in rows where sent[row.externalID] == row.updatedAt {
            row.sentAt = now
        }
        do {
            try fresh.save()
        } catch {
            Self.log.error("Could not mark Health days sent: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "sync.metrics-sent")
        }
    }
}
