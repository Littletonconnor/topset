import APIClient
import Contracts
import Foundation
import SwiftData

/// The AI's saved reports, read from the server: only what is newer than the
/// newest the phone holds, so a pass costs one small request.
extension SyncEngine {
    func pullReports(using api: TopsetAPI) async throws {
        var newest = FetchDescriptor<SavedReport>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        newest.fetchLimit = 1
        let since = Diagnostics.attempt { try modelContext.fetch(newest) }?.first?.createdAt
        let records = try await api.reports(since: since)
        guard !records.isEmpty else { return }
        let known = Set(
            (Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<SavedReport>()) } ?? []).map(\.id))
        for record in records where !known.contains(record.id) {
            modelContext.insert(SavedReport(record))
        }
        save()
    }
}
