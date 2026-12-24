import Contracts
import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// The Topset API under /v1. Only `Store` uses it, from its sync actor, so no
/// screen ever waits on the network (RFC 0008). Every request is built from
/// the generated route table (`Generated/Routes.swift`), so the phone can only
/// call routes the contract names, with their method, path and success codes.
public struct TopsetAPI: Sendable {
    public let baseURL: URL
    private let token: String
    private let transport: any HTTPTransport
    private let onAnswer: @Sendable (RequestReport) -> Void

    /// - Parameters:
    ///   - baseURL: the API's origin, such as https://mcp.gettopset.app.
    ///   - token: the bearer token from sign-in.
    ///   - transport: the network; a stub in tests.
    ///   - onAnswer: told how every request went, for the app's logs.
    public init(
        baseURL: URL, token: String, transport: any HTTPTransport = URLSessionTransport(),
        onAnswer: @escaping @Sendable (RequestReport) -> Void = { _ in }
    ) {
        self.baseURL = baseURL
        self.token = token
        self.transport = transport
        self.onAnswer = onAnswer
    }

    /// The workouts between two local dates ("2026-12-01"), both included,
    /// and the date of the newest workout before them.
    public func sessions(from: String, to: String) async throws -> SessionPage {
        let query = [URLQueryItem(name: "from", value: from), URLQueryItem(name: "to", value: to)]
        return try await fetch(.listSessions, query: query, as: SessionPage.self)
    }

    /// Creates or replaces a whole session. Idempotent: the same body twice is
    /// the same as once, so the outbox can resend after a timeout.
    public func putSession(_ session: SessionRecord) async throws {
        try await send(.putSession(id: session.id.rawValue), body: session)
    }

    /// Deletes a session. A session the server never saw counts as deleted.
    public func deleteSession(_ id: SessionID) async throws {
        try await send(.deleteSession(id: id.rawValue), alsoAccepting: [404])
    }

    /// Adds or replaces days of Apple Health metrics. Idempotent: each day is
    /// matched by its external id, so a resend replaces instead of adding.
    public func saveMetrics(_ batch: MetricBatchRecord) async throws {
        try await send(.saveMetrics, body: batch)
    }

    /// The lifter's AI drafts, pending ones by default, with a count of any this build can't read.
    public func proposals(status: ProposalRecord.Status? = .pending) async throws -> ProposalList {
        let query = [URLQueryItem(name: "status", value: status?.rawValue ?? "all")]
        return try await fetch(.listProposals, query: query, as: ProposalList.self)
    }

    /// Accepts a draft under the ids the phone already gave what it writes.
    /// Resending the same ids after a lost answer succeeds again.
    public func acceptProposal(_ id: ProposalID, ids: DecisionIDs = DecisionIDs()) async throws {
        try await send(.acceptProposal(id: id.rawValue), body: ids)
    }

    /// Rejects a draft, with an optional note the AI that drafted it can read,
    /// logged under the phone's change id.
    public func rejectProposal(_ id: ProposalID, note: String? = nil, changeID: ChangeID? = nil) async throws {
        let body = RejectBody(note: note, changeID: changeID)
        try await send(.rejectProposal(id: id.rawValue), body: body)
    }

    /// Sends a route with a JSON body. Throws `APIError` unless it answers a success code.
    @discardableResult
    func send(_ route: Route, body: some Encodable, alsoAccepting: Set<Int> = []) async throws -> Data {
        var request = request(route, query: [])
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try WireFormat.encoder().encode(body)
        return try await send(request, as: route, accepting: route.success.union(alsoAccepting))
    }

    /// Sends a route with no body. Throws `APIError` unless it answers a success code.
    @discardableResult
    func send(_ route: Route, query: [URLQueryItem] = [], alsoAccepting: Set<Int> = []) async throws -> Data {
        try await send(request(route, query: query), as: route, accepting: route.success.union(alsoAccepting))
    }

    /// What challenges have gained since the first apps, all cardio and more
    /// than one friend, which the server leaves out unless an app says it can read them.
    static let knows = "minutes,several"

    func request(_ route: Route, query: [URLQueryItem]) -> URLRequest {
        var url = baseURL.appending(path: route.path)
        if !query.isEmpty { url = url.appending(queryItems: query) }
        var request = URLRequest(url: url)
        request.httpMethod = route.method
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(Self.knows, forHTTPHeaderField: "X-Topset-Knows")
        return request
    }

    /// Sends a route with no body and decodes its answer.
    func fetch<Answer: Decodable>(_ route: Route, query: [URLQueryItem] = [], as type: Answer.Type) async throws
        -> Answer
    {
        try WireFormat.decoder().decode(type, from: try await send(route, query: query))
    }

    @discardableResult
    private func send(_ request: URLRequest, as route: Route, accepting statuses: Set<Int>) async throws -> Data {
        var request = request
        let reference = UUID().uuidString.lowercased()
        request.setValue(reference, forHTTPHeaderField: RequestReport.header)
        let began = ContinuousClock.now
        func answered(status: Int? = nil, networkCode: Int? = nil) {
            onAnswer(
                RequestReport(
                    reference: reference, method: route.method, endpoint: route.name, status: status,
                    networkCode: networkCode, ms: (ContinuousClock.now - began) / .milliseconds(1),
                    succeeded: status.map(statuses.contains) ?? false))
        }
        let data: Data
        let response: HTTPURLResponse
        do {
            (data, response) = try await transport.send(request)
        } catch let error as APIError {
            answered()
            throw error
        } catch let error where Self.isCancellation(error) {
            // Stopped on purpose, not offline: the caller decides what that means.
            throw CancellationError()
        } catch {
            answered(networkCode: (error as? URLError)?.code.rawValue)
            throw APIError.unavailable(status: nil)
        }
        answered(status: response.statusCode)
        guard !statuses.contains(response.statusCode) else { return data }
        let message = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.message
        throw APIError(status: response.statusCode, message: message)
    }
}

extension TopsetAPI {
    static func isCancellation(_ error: any Error) -> Bool {
        error is CancellationError || (error as? URLError)?.code == .cancelled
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
