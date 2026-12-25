import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// Sends one request. URLSession in the app; a stub in tests.
public protocol HTTPTransport: Sendable {
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

/// The real network. Sync waits for connectivity rather than failing at once
/// in a basement gym; sign-in, which a screen waits on, gives up sooner.
///
/// A connection can die without a word when the phone changes network or wakes
/// up, and iOS then waits on it: a sync on a phone took 36 seconds that way,
/// with a server that answered in 50 ms. So a read that hears nothing for
/// `patience` seconds is asked again over a new connection, with the full
/// timeout. Writes are never repeated here; the outbox sends them again.
public struct URLSessionTransport: HTTPTransport {
    /// Seconds a read may hear nothing before it is asked again.
    static let patience: TimeInterval = 5

    private let session: URLSession
    /// Opens no connection until a read has to be asked again.
    private let spare: URLSession
    private let timeout: TimeInterval

    /// - Parameters:
    ///   - waitsForConnectivity: hold requests until there is a network.
    ///   - timeout: seconds before a request gives up, waiting included.
    public init(waitsForConnectivity: Bool = true, timeout: TimeInterval = 60) {
        let configuration = URLSessionConfiguration.default
        #if !canImport(FoundationNetworking)
            configuration.waitsForConnectivity = waitsForConnectivity
        #endif
        configuration.timeoutIntervalForRequest = min(timeout, configuration.timeoutIntervalForRequest)
        configuration.timeoutIntervalForResource = timeout
        self.timeout = timeout
        session = URLSession(configuration: configuration)
        spare = URLSession(configuration: configuration)
    }

    public func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await Self.askingAgain(
            request, within: timeout, first: { try await session.data(for: $0) },
            again: { try await spare.data(for: $0) })
        guard let http = response as? HTTPURLResponse else { throw APIError.notHTTP }
        return (data, http)
    }

    /// Sends a read with `patience`, and once more, as it was, when that ran out or the connection was lost.
    static func askingAgain<Answer>(
        _ request: URLRequest, within timeout: TimeInterval, first: (URLRequest) async throws -> Answer,
        again: (URLRequest) async throws -> Answer
    ) async throws -> Answer {
        guard request.httpMethod == "GET", timeout > patience else { return try await first(request) }
        var hurried = request
        hurried.timeoutInterval = patience
        do {
            return try await first(hurried)
        } catch let error as URLError where error.code == .timedOut || error.code == .networkConnectionLost {
            return try await again(request)
        }
    }
}
