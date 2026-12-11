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

    private func request(path: String, method: String) -> URLRequest {
        var request = URLRequest(url: baseURL.appending(path: path))
        request.httpMethod = method
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }

    private func send(_ request: URLRequest, accepting statuses: Set<Int>) async throws {
        let data: Data
        let response: HTTPURLResponse
        do {
            (data, response) = try await transport.send(request)
        } catch let error as APIError {
            throw error
        } catch {
            throw APIError.unavailable(status: nil)
        }
        guard !statuses.contains(response.statusCode) else { return }
        let message = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.message
        throw APIError(status: response.statusCode, message: message)
    }
}

/// The API's error shape: `{ "error": "invalid_input", "message": "..." }`.
private struct ErrorBody: Decodable {
    let error: String
    let message: String?
}
