import Contracts
import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// The Topset API under /v1. Only `Store` uses it, from its sync actor, so no
/// screen ever waits on the network (RFC 0008).
public struct TopsetAPI: Sendable {
    public let baseURL: URL
    private let token: String
    private let transport: any HTTPTransport

    /// - Parameters:
    ///   - baseURL: the API's origin, such as https://mcp.topset.app.
    ///   - token: the bearer token from sign-in.
    public init(baseURL: URL, token: String, transport: any HTTPTransport = URLSessionTransport()) {
        self.baseURL = baseURL
        self.token = token
        self.transport = transport
    }

    /// Creates or replaces a whole session. Idempotent: the same body twice is
    /// the same as once, so the outbox can resend after a timeout.
    public func putSession(_ session: SessionRecord) async throws {
        var request = request(path: "v1/sessions/\(session.id.rawValue)", method: "PUT")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try WireFormat.encoder().encode(session)
        try await send(request, accepting: [204])
    }

    /// Deletes a session. A session the server never saw counts as deleted.
    public func deleteSession(_ id: SessionID) async throws {
        try await send(request(path: "v1/sessions/\(id.rawValue)", method: "DELETE"), accepting: [204, 404])
    }

    /// Adds or replaces days of Apple Health metrics. Idempotent: each day is
    /// matched by its external id, so a resend replaces instead of adding.
    public func saveMetrics(_ batch: MetricBatchRecord) async throws {
        var request = request(path: "v1/metrics", method: "POST")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try WireFormat.encoder().encode(batch)
        try await send(request, accepting: [204])
    }

    /// The lifter's AI drafts, pending ones by default.
    public func proposals(status: ProposalRecord.Status? = .pending) async throws -> [ProposalRecord] {
        var request = request(path: "v1/proposals", method: "GET")
        request.url = request.url?.appending(queryItems: [
            URLQueryItem(name: "status", value: status?.rawValue ?? "all")
        ])
        let data = try await send(request, accepting: [200])
        return try WireFormat.decoder().decode(ProposalList.self, from: data).proposals
    }

    /// Accepts a draft under the ids the phone already gave what it writes.
    /// Resending the same ids after a lost answer succeeds again.
    public func acceptProposal(_ id: ProposalID, ids: DecisionIDs = DecisionIDs()) async throws {
        try await send(post("v1/proposals/\(id.rawValue)/accept", body: ids), accepting: [200])
    }

    /// Rejects a draft, with an optional note the AI that drafted it can read,
    /// logged under the phone's change id.
    public func rejectProposal(_ id: ProposalID, note: String? = nil, changeID: ChangeID? = nil) async throws {
        let body = RejectBody(note: note, changeID: changeID)
        try await send(post("v1/proposals/\(id.rawValue)/reject", body: body), accepting: [200])
    }

    func post(_ path: String, body: some Encodable) throws -> URLRequest {
        var request = request(path: path, method: "POST")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try WireFormat.encoder().encode(body)
        return request
    }

    func request(path: String, method: String) -> URLRequest {
        var request = URLRequest(url: baseURL.appending(path: path))
        request.httpMethod = method
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }

    @discardableResult
    func send(_ request: URLRequest, accepting statuses: Set<Int>) async throws -> Data {
        let data: Data
        let response: HTTPURLResponse
        do {
            (data, response) = try await transport.send(request)
        } catch let error as APIError {
            throw error
        } catch {
            throw APIError.unavailable(status: nil)
        }
        guard !statuses.contains(response.statusCode) else { return data }
        let message = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.message
        throw APIError(status: response.statusCode, message: message)
    }
}

/// POST /v1/proposals/:id/reject. The note is written as null when absent;
/// the change id is left out when the phone has none.
private struct RejectBody: Encodable {
    let note: String?
    let changeID: ChangeID?

    enum CodingKeys: String, CodingKey {
        case note
        case changeID = "change_id"
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(note, forKey: .note)
        try container.encodeIfPresent(changeID, forKey: .changeID)
    }
}

/// The API's error shape: `{ "error": "invalid_input", "message": "..." }`.
private struct ErrorBody: Decodable {
    let error: String
    let message: String?
}
