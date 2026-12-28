import APIClient
import Contracts
import Foundation
import SwiftData

/// The AI's saved reports, read from the server: only what is newer than the
/// newest the phone holds, so a pass costs one small request.
extension SyncEngine {
    func pullReports(using api: TopsetAPI) async throws {
        take(try await api.reports(since: newestReport()))
    }

    /// When the newest report on the phone was saved.
    func newestReport() -> Date? {
        var newest = FetchDescriptor<SavedReport>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        newest.fetchLimit = 1
        return Diagnostics.attempt { try modelContext.fetch(newest) }?.first?.createdAt
    }

    func take(_ records: [SavedReportRecord]) {
        guard !records.isEmpty else { return }
        let known = Set(
            (Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<SavedReport>()) } ?? []).map(\.id))
        for record in records where !known.contains(record.id) {
            modelContext.insert(SavedReport(record))
        }
        save()
    }
}
