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
public struct URLSessionTransport: HTTPTransport {
    private let session: URLSession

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
        session = URLSession(configuration: configuration)
    }

    public func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw APIError.notHTTP }
        return (data, http)
    }
}
