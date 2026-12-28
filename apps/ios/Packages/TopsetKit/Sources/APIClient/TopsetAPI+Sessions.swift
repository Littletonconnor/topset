import Contracts
import Foundation

/// What this phone last knew the server to hold of a workout, sent with each
/// change so a phone never saves over what another one logged.
public enum SessionBase: Equatable, Sendable {
    /// Stored under this revision.
    case rev(Int)
    /// Not stored yet, as far as this phone knows.
    case none
    /// Replace whatever is stored.
    case any

    var text: String {
        switch self {
        case .rev(let rev): "\(rev)"
        case .none: "none"
        case .any: "any"
        }
    }
}

extension TopsetAPI {
    /// The status when the workout changed on the server since the base: nothing was stored.
    public static let changedSinceBase = 412

    /// Creates or replaces a whole session, unless it changed since `base`:
    /// then it throws a refusal with `changedSinceBase`. Idempotent, so the
    /// outbox can resend after a timeout. Returns the revision it is stored
    /// under, or nil from a server that doesn't say.
    @discardableResult
    public func putSession(_ session: SessionRecord, base: SessionBase = .any) async throws -> Int? {
        let query = [URLQueryItem(name: "base_rev", value: base.text)]
        let answer = try await send(.putSession(id: session.id.rawValue), query: query, body: session)
        // Stored, whatever the answer reads like: failing here would send it again for nothing.
        return (try? WireFormat.decoder().decode(Saved.self, from: answer))?.rev
    }

    /// One workout as the server holds it; nil when it has none, or it was deleted.
    public func session(_ id: SessionID) async throws -> SessionRecord? {
        do {
            return try await fetch(.getSession(id: id.rawValue), as: SessionRecord.self)
        } catch APIError.rejected(status: 404, message: _) {
            return nil
        }
    }

    /// What changed since a marker an earlier answer gave, a page at a time, or every workout without one.
    /// Nil from a server from before it, which has no such list.
    public func sessionChanges(since marker: String?) async throws -> SessionChangesPage? {
        let query = marker.map { [URLQueryItem(name: "since", value: $0)] } ?? []
        do {
            return try await fetch(.listSessionChanges, query: query, as: SessionChangesPage.self)
        } catch APIError.rejected(status: 404, message: _) {
            return nil
        }
    }

    /// Deletes a session. A session the server never saw counts as deleted.
    public func deleteSession(_ id: SessionID) async throws {
        try await send(.deleteSession(id: id.rawValue), alsoAccepting: [404])
    }

    /// `SessionSaved` in packages/schema/src/routes.ts.
    private struct Saved: Decodable {
        let rev: Int
    }
}
