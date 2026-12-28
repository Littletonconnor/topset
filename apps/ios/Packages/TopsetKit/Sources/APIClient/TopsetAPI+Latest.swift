import Contracts
import Foundation

/// The one request an open app makes each minute.
extension TopsetAPI {
    /// Drafts, connections, reports, goals, insights, friends and challenges, each left out while the copy
    /// whose stamp is in `held` still stands. Reports are those saved after `since`.
    public func latest(held: [String: String] = [:], reportsSince since: Date?) async throws -> LatestRecord {
        var query = held.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        if let since { query.append(URLQueryItem(name: "reports_since", value: since.formatted(.iso8601))) }
        return try await fetch(.getLatest, query: query, as: LatestRecord.self)
    }
}
