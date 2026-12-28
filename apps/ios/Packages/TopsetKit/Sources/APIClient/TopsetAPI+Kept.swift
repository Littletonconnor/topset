import Contracts
import Foundation

/// What the app keeps for the lifter, and the body metrics a phone they just
/// signed in on reads back.
extension TopsetAPI {
    /// Everything kept, or only what changed since `asOf` of an earlier answer.
    public func kept(since asOf: String? = nil) async throws -> KeptRecord {
        let query = asOf.map { [URLQueryItem(name: "since", value: $0)] } ?? []
        return try await fetch(.getKept, query: query, as: KeptRecord.self)
    }

    /// Stores the values that changed here. Idempotent.
    public func putKept(_ items: [KeptItemRecord]) async throws {
        try await send(.putKept, body: KeptItemsRecord(items: items))
    }

    /// One photo's or route's bytes; nil when it was deleted since.
    public func keptFile(_ key: String) async throws -> Data? {
        do {
            return try await fetch(
                .getKeptFile, query: [URLQueryItem(name: "key", value: key)], as: KeptFileRecord.self
            )
            .bytes
        } catch APIError.rejected(status: 404, _) {
            return nil
        }
    }

    /// Stores one photo or route; no bytes deletes it. Idempotent.
    public func putKeptFile(_ key: String, bytes: Data?) async throws {
        try await send(.putKeptFile, body: KeptFileRecord(key: key, bytes: bytes))
    }

    public func metrics() async throws -> [MetricListRecord.Stored] {
        try await fetch(.listMetrics, as: MetricListRecord.self).metrics
    }
}
